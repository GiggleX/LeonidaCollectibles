// Takes the game's own descriptions of the vehicles out of data.rpf of the player's game, for the mod's menu. Only reads the game.
// A text table is one or more packed blocks, each at a multiple of 16 bytes: keys, places of the texts, texts.
using System;
using System.Collections.Generic;
using System.IO;
using System.IO.Compression;
using System.Text;
using System.Text.RegularExpressions;

public static class GameTexts
{
    static readonly string[] Lang = { "en", "de", "es", "pt" };
    // How one of the descriptions starts in each language: that tells the tables apart.
    static readonly string[] Start = { "Robust commercial van", "Robuster Van", "Furgoneta comercial robusta", "Van comercial robusta" };

    static byte[] Unpack(byte[] d, int at, int len, int most)
    {
        if (at + 6 > len || d[at] != 0x78 || d[at + 1] != 0xDA) return null;
        byte[] o = new byte[most]; int got = 0;
        try
        {
            using (DeflateStream z = new DeflateStream(new MemoryStream(d, at + 2, len - at - 2), CompressionMode.Decompress))
                while (got < most) { int r = z.Read(o, got, most - got); if (r <= 0) break; got += r; }
        }
        catch (InvalidDataException) { return null; }
        Array.Resize(ref o, got);
        return o;
    }

    static int Find(byte[] d, byte[] what)
    {
        for (int i = 0; i + what.Length <= d.Length; i++)
        {
            int k = 0;
            while (k < what.Length && d[i + k] == what[k]) k++;
            if (k == what.Length) return i;
        }
        return -1;
    }

    static Dictionary<uint, string> Table(byte[] x)
    {
        int q = Find(x, new byte[] { 0x89, 0x88, 0x47, 0xA8 });
        if (q < 0 || q + 64 > x.Length) return null;
        int places = BitConverter.ToInt32(x, q + 8) & 0xFFFFFFF, count = BitConverter.ToInt32(x, q + 4) / 16;
        int keys = BitConverter.ToInt32(x, q + 40) & 0xFFFFFFF, size = BitConverter.ToInt32(x, q + 36), texts = BitConverter.ToInt32(x, q + 56) & 0xFFFFFFF;
        if (size < 0 || count < 0 || keys + (long)size > x.Length || places + 16L * count > x.Length) return null;
        Dictionary<uint, string> o = new Dictionary<uint, string>();
        for (int b = keys; b + 272 <= keys + size; b += 272)   // 17 rows of 16 bytes, the first is about the group
            for (int a = b + 16; a < b + 272; a += 16)
            {
                ulong v = BitConverter.ToUInt64(x, a + 8);
                if ((v & 1) == 0 || (v >> 24) >= (ulong)count) continue;
                long s = texts + (long)(BitConverter.ToUInt64(x, places + 16 * (int)(v >> 24) + 8) >> 20);
                if (s >= x.Length) continue;
                int e = Array.IndexOf(x, (byte)0, (int)s);
                if (e > s) o[BitConverter.ToUInt32(x, a)] = Encoding.UTF8.GetString(x, (int)s, e - (int)s);
            }
        return o;
    }

    // rows: "id key" of each vehicle. Writes leonidacollectibles_about_<language>.luau into the folder; says how many texts each got.
    public static string[] Save(string data, string[] rows, string folder)
    {
        const int Step = 32 << 20, More = 1 << 20, Page = 65536;
        List<string> said = new List<string>();
        HashSet<string> done = new HashSet<string>();
        using (FileStream f = new FileStream(data, FileMode.Open, FileAccess.Read, FileShare.ReadWrite))
        {
            byte[] d = new byte[Step + More];
            for (long from = 0; from < f.Length && done.Count < Lang.Length; from += Step)
            {
                f.Position = from;
                int len = 0, r;
                while (len < d.Length && (r = f.Read(d, len, d.Length - len)) > 0) len += r;
                for (int i = 0; i < Step && i < len; i += 16)
                {
                    if (d[i] != 0x78 || i + 1 >= len || d[i + 1] != 0xDA) continue;
                    byte[] x = Unpack(d, i, len, 24);
                    if (x == null || x.Length < 24 || x[16] != 0x30 || x[17] != 0x44 || x[18] != 0x52 || x[19] != 0x50) continue;
                    x = Unpack(d, i, len, Page);
                    if (x == null) continue;
                    int lang = -1;
                    for (int n = 0; n < Lang.Length && lang < 0; n++) if (!done.Contains(Lang[n]) && Find(x, Encoding.UTF8.GetBytes(Start[n])) >= 0) lang = n;
                    if (lang < 0) continue;
                    if (x.Length == Page)   // there may be a second block
                        for (int p = i + 16; p < i + (More >> 1) && p < len; p += 16)
                        {
                            byte[] y = Unpack(d, p, len, Page);
                            if (y == null || y.Length < 256) continue;
                            int was = x.Length;
                            Array.Resize(ref x, was + y.Length);
                            Array.Copy(y, 0, x, was, y.Length);
                            break;
                        }
                    Dictionary<uint, string> t = Table(x);
                    if (t == null) continue;
                    StringBuilder o = new StringBuilder("--!nonstrict\n-- The game's own descriptions, taken out of this game by install.bat. Not part of the mod: please don't share this file.\nreturn {\n");
                    int had = 0;
                    foreach (string row in rows)
                    {
                        string[] w = row.Split(' ');
                        string s;
                        if (w.Length != 2 || !t.TryGetValue(Convert.ToUInt32(w[1], 16), out s)) continue;
                        s = Regex.Replace(s, "~[^~]*~", "").Replace('\u00a0', ' ').Replace('\u202f', ' ');
                        s = Regex.Replace(s, "[\\x00-\\x1f]+", " ").Trim().Replace("\\", "\\\\").Replace("\"", "\\\"");
                        o.Append("[\"" + w[0] + "\"] = \"" + s + "\",\n");
                        had++;
                    }
                    if (had == 0) continue;
                    File.WriteAllText(Path.Combine(folder, "leonidacollectibles_about_" + Lang[lang] + ".luau"), o.Append("}\n").ToString(), new UTF8Encoding(false));
                    done.Add(Lang[lang]);
                    said.Add(Lang[lang] + " " + had);
                }
            }
        }
        return said.ToArray();
    }
}
