// Takes the names that the running game can't give (with grammar forms, or in tables it hasn't loaded) and the descriptions of the vehicles out of the
// player's own game, for all of its languages. Only reads the game. names.txt says where they are; another version of a file is left alone.
using System;
using System.Collections.Generic;
using System.IO;
using System.IO.Compression;
using System.Text;
using System.Text.RegularExpressions;

public static class GameNames
{
    static uint[] crcs;
    static uint Crc(byte[] d)
    {
        if (crcs == null)
        {
            crcs = new uint[256];
            for (uint n = 0; n < 256; n++) { uint c = n; for (int k = 0; k < 8; k++) c = (c & 1) != 0 ? 0xEDB88320 ^ (c >> 1) : c >> 1; crcs[n] = c; }
        }
        uint r = 0xFFFFFFFF;
        foreach (byte b in d) r = crcs[(r ^ b) & 255] ^ (r >> 8);
        return ~r;
    }

    // One text table. Its list of blocks has rows of 16 bytes: hash, size, place (low 28 bits), 0. It begins with the block of the places, 0xA8478889.
    class Table
    {
        readonly byte[] d;
        readonly List<uint> kind = new List<uint>();
        readonly List<int> start = new List<int>();
        readonly Dictionary<uint, ulong> keys = new Dictionary<uint, ulong>();
        public Table(byte[] data)
        {
            d = data;
            int at = 0, size = 0;
            while (BitConverter.ToUInt32(d, at) != 0xA8478889) at++;
            for (; at + 16 <= d.Length; at += 16)
            {
                int long_ = BitConverter.ToInt32(d, at + 4); uint place = BitConverter.ToUInt32(d, at + 8);
                if (BitConverter.ToUInt32(d, at + 12) != 0 || long_ == 0 || place >> 28 != 5) break;
                if (kind.Count == 2) size = long_;
                kind.Add(BitConverter.ToUInt32(d, at)); start.Add((int)(place & 0xFFFFFFF));
            }
            for (int g = start[2]; g + 272 <= start[2] + size; g += 272)   // 17 rows of 16 bytes, the first is about the group
                for (int r = g + 16; r < g + 272; r += 16)
                {
                    ulong v = BitConverter.ToUInt64(d, r + 8);
                    if ((v & 0xFFFFF) != 0) keys[BitConverter.ToUInt32(d, r)] = v;
                }
        }
        int At(ulong p) { return start[(int)(p & 0xFFFFF) - 1] + (int)(p >> 20); }   // low 20 bits: number of the block, from 1
        string Text(ulong p) { int s = At(p); return Encoding.UTF8.GetString(d, s, Array.IndexOf(d, (byte)0, s) - s); }
        public string Get(uint label)
        {
            ulong v;
            if (!keys.TryGetValue(label, out v)) return null;
            int rec = At(v);
            string s = null;
            if (kind[(int)(v & 0xFFFFF) - 1] != 0x956A9DF5) s = Text(BitConverter.ToUInt64(d, rec + 8));
            else
            {
                // Grammar forms of 32 bytes: text, mark, then fields that are 0 in the basic form. The one with the mark 0x10000, or without any, or the first.
                int count = BitConverter.ToInt32(d, rec + 8), from = At(BitConverter.ToUInt64(d, rec + 16));
                foreach (uint mark in new uint[] { 0x10000, 0 })
                    for (int i = 0; i < count && s == null; i++)
                    {
                        int f = from + 32 * i; bool basic = BitConverter.ToUInt32(d, f + 8) == mark;
                        for (int k = 12; k < 32; k += 4) basic = basic && BitConverter.ToUInt32(d, f + k) == 0;
                        if (basic) s = Text(BitConverter.ToUInt64(d, f));
                    }
                if (s == null) s = Text(BitConverter.ToUInt64(d, from));
            }
            s = Regex.Replace(s.Replace("~n~", " "), "~[^~]*~", "").Replace('\u00a0', ' ').Replace('\u202f', ' ');
            return Regex.Replace(s, "[\\x00-\\x20]+", " ").Trim();
        }
    }

    static byte[] Read(string game, string[] t)
    {
        string path = Path.Combine(game, t[3].Replace('/', '\\'));
        if (!File.Exists(path) || new FileInfo(path).Length != long.Parse(t[4])) return null;
        MemoryStream all = new MemoryStream();
        using (FileStream f = new FileStream(path, FileMode.Open, FileAccess.Read, FileShare.ReadWrite))
            foreach (string part in t[6].Split(','))   // distance from the beginning + packed length > unpacked length
            {
                string[] n = part.Split('+', '>');
                byte[] packed = new byte[int.Parse(n[1])], o = new byte[int.Parse(n[2])]; int got = 0, r;
                f.Position = long.Parse(t[5]) + long.Parse(n[0]);
                while (got < packed.Length && (r = f.Read(packed, got, packed.Length - got)) > 0) got += r;
                got = 0;
                using (DeflateStream z = new DeflateStream(new MemoryStream(packed, 2, packed.Length - 2), CompressionMode.Decompress))
                    while (got < o.Length && (r = z.Read(o, got, o.Length - got)) > 0) got += r;
                all.Write(o, 0, got);
            }
        byte[] x = all.ToArray();
        return Crc(x) == Convert.ToUInt32(t[7], 16) ? x : null;
    }

    static string Quoted(string s) { return "\"" + s.Replace("\\", "\\\\").Replace("\"", "\\\"") + "\""; }

    // lines: names.txt. about: "id label" of each vehicle's description. Writes leonidacollectibles_game_<mark>.luau for each language but English;
    // the mark is the CRC-32 of one text that is different in every language. Says how many names each got, and which tables could not be read.
    public static string[] Save(string game, string[] lines, string[] about, string folder)
    {
        Dictionary<string, string[]> tables = new Dictionary<string, string[]>();
        Dictionary<string, Table> open = new Dictionary<string, Table>();
        List<string> languages = new List<string>(), said = new List<string>();
        foreach (string line in lines)
            if (line.StartsWith("T "))
            {
                string[] t = line.Split(' ');
                tables[t[1] + " " + t[2]] = t;
                if (t[1] != "american" && !languages.Contains(t[1])) languages.Add(t[1]);
            }
        foreach (string lang in languages)
        {
            open.Clear();
            Func<string, uint, string> get = delegate(string table, uint label)
            {
                Table t;
                if (!open.TryGetValue(table, out t))
                {
                    byte[] x = null;
                    try { x = Read(game, tables[lang + " " + table]); } catch (InvalidDataException) { }
                    if (x == null) said.Add("not read: " + lang + " " + table);
                    open[table] = t = x == null ? null : new Table(x);
                }
                return t == null ? null : t.Get(label);
            };
            StringBuilder names = new StringBuilder(), told = new StringBuilder(); int had = 0; string first = null;
            foreach (string line in lines)
            {
                string[] w = line.Split(' ');   // N table label languages id which
                if (w[0] != "N" || Array.IndexOf(w[3].Split(','), lang) < 0) continue;
                string s = get(w[1], Convert.ToUInt32(w[2], 16));
                if (w[5] == "A") { first = s; continue; }
                if (string.IsNullOrEmpty(s) || w[5] == "B" && string.IsNullOrEmpty(first)) continue;
                if (w[5] == "B") s = first + " & " + s;
                names.Append("[\"" + w[4] + "\"]=" + Quoted(s) + ",\n"); had++;
            }
            foreach (string row in about)
            {
                string[] w = row.Split(' ');
                string s = w.Length == 2 ? get("8ed87f72", Convert.ToUInt32(w[1], 16)) : null;
                if (!string.IsNullOrEmpty(s)) told.Append("[\"" + w[0] + "\"]=" + Quoted(s) + ",\n");
            }
            if (names.Length + told.Length == 0) continue;
            File.WriteAllText(Path.Combine(folder, "leonidacollectibles_game_" + tables[lang + " 43bace08"][8] + ".luau"),
                "--!nonstrict\n-- The game's own names, taken out of this game by install.bat. Not part of the mod: please don't share this file.\nreturn { names = {\n" + names + "}, about = {\n" + told + "} }\n", new UTF8Encoding(false));
            said.Add(lang + " " + had);
        }
        return said.ToArray();
    }
}
