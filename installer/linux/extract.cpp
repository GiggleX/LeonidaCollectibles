// Leonida Collectibles for Linux: takes the pictures, the descriptions of the vehicles and the names in other languages out of the
// player's own copy of the game. Only reads the game. A port of installer/pictures.cs, texts.cs and names.cs; keep them in step.
//
// The picture decoding is a port of bcpack-rs by Ahmet Dedeler (https://github.com/Ahmet-Dedeler/bcpack-rs),
// SPDX-License-Identifier: MIT OR Apache-2.0, with the rANS decoder of Microsoft's silicon-rans (MIT License, Copyright (c)
// Microsoft Corporation). pictures.cs has the complete notes, and licenses/bcpack-rs-MIT.txt the licence.
//
// usage: extract <game folder> <installer folder> <output folder>
#include "tables.hpp"
#include <algorithm>
#include <array>
#include <cmath>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <filesystem>
#include <fstream>
#include <functional>
#include <map>
#include <memory>
#include <set>
#include <sstream>
#include <stdexcept>
#include <string>
#include <strings.h>
#include <unordered_map>
#include <vector>
namespace fs = std::filesystem;
using Bytes = std::vector<uint8_t>;
using std::string;
typedef uint32_t u32;
typedef uint64_t u64;

[[noreturn]] static void bad(const char* why = "a packed picture could not be decoded") { throw std::runtime_error(why); }
static u32 U32(const uint8_t* b) { return b[0] | b[1] << 8 | b[2] << 16 | (u32)b[3] << 24; }
static u64 U64(const uint8_t* b) { return U32(b) | (u64)U32(b + 4) << 32; }
static u32 u32at(const Bytes& b, size_t p) { if (p + 4 > b.size()) bad("a table is cut short"); return U32(&b[p]); }
static u64 u64at(const Bytes& b, size_t p) { if (p + 8 > b.size()) bad("a table is cut short"); return U64(&b[p]); }

// ---- files ---------------------------------------------------------------------------------------------------------
// Windows doesn't tell upper from lower case, and copies of the game may differ in it.
static fs::path find_file(fs::path at, const string& rel)
{
    std::stringstream parts(rel);
    for (string part; std::getline(parts, part, '/');) {
        std::error_code ec;
        if (fs::exists(at / part, ec)) { at /= part; continue; }
        bool got = false;
        for (fs::directory_iterator it(at, ec), end; !ec && it != end; it.increment(ec))
            if (strcasecmp(it->path().filename().string().c_str(), part.c_str()) == 0) { at = it->path(); got = true; break; }
        if (!got) return {};
    }
    return at;
}
struct File {
    FILE* f; int64_t size = 0;
    explicit File(const fs::path& p) : f(p.empty() ? nullptr : fopen(p.string().c_str(), "rb"))
    {
        if (!f) bad("the file could not be opened");
        fseeko(f, 0, SEEK_END); size = ftello(f);
    }
    ~File() { fclose(f); }
    File(const File&) = delete;
    size_t some(int64_t at, uint8_t* to, size_t len) { return fseeko(f, at, SEEK_SET) ? 0 : fread(to, 1, len, f); }
    Bytes read(int64_t at, int64_t len)
    {
        if (at < 0 || len < 0 || len > (64 << 20) || at + len > size) bad("the file is cut short or damaged");
        Bytes b(len);
        if (len && some(at, b.data(), len) != (size_t)len) bad("the file could not be read to the end");
        return b;
    }
};
static std::vector<string> lines(const fs::path& p)
{
    std::ifstream in(p); if (!in) bad("a list of the installer is missing");
    std::vector<string> o;
    for (string s; std::getline(in, s);) { if (!s.empty() && s.back() == '\r') s.pop_back(); if (!s.empty()) o.push_back(s); }
    return o;
}
static std::vector<string> split(const string& s, char c)
{
    std::vector<string> o; std::stringstream in(s);
    for (string p; std::getline(in, p, c);) o.push_back(p);
    return o;
}
static void write(const fs::path& p, const void* d, size_t n)
{
    std::ofstream o(p, std::ios::binary); o.write((const char*)d, n); o.close();
    if (!o) throw fs::filesystem_error("could not be written", p, std::make_error_code(std::errc::io_error));
}

// ---- deflate (RFC 1951) --------------------------------------------------------------------------------------------
// At most `most` bytes. False when the data is damaged before that. What comes before the end of cut data counts.
struct Inflate {
    const uint8_t* d; size_t len, pos = 0, most; u32 hold = 0; int have = 0; bool dry = false; Bytes o = {};
    struct Codes { uint16_t count[16], symbol[288]; };
    int bits(int n)
    {
        while (have < n) { if (pos >= len) { dry = true; return 0; } hold |= (u32)d[pos++] << have; have += 8; }
        int v = hold & ((1u << n) - 1); hold >>= n; have -= n; return v;
    }
    static bool build(Codes& c, const uint8_t* l, int n)
    {
        memset(c.count, 0, sizeof c.count);
        for (int i = 0; i < n; i++) c.count[l[i]]++;
        int left = 1; for (int i = 1; i < 16; i++) { left = left * 2 - c.count[i]; if (left < 0) return false; }
        int at[16]; at[1] = 0; for (int i = 1; i < 15; i++) at[i + 1] = at[i] + c.count[i];
        for (int i = 0; i < n; i++) if (l[i]) c.symbol[at[l[i]]++] = i;
        return true;
    }
    int code(const Codes& c)
    {
        int v = 0, first = 0, index = 0;
        for (int i = 1; i < 16; i++) {
            v |= bits(1); if (dry) return -1;
            int n = c.count[i]; if (v - n < first) return c.symbol[index + v - first];
            index += n; first = (first + n) << 1; v <<= 1;
        }
        return -1;
    }
    bool run()
    {
        static const uint16_t LB[] = { 3,4,5,6,7,8,9,10,11,13,15,17,19,23,27,31,35,43,51,59,67,83,99,115,131,163,195,227,258 }, LX[] = { 0,0,0,0,0,0,0,0,1,1,1,1,2,2,2,2,3,3,3,3,4,4,4,4,5,5,5,5,0 },
            DB[] = { 1,2,3,4,5,7,9,13,17,25,33,49,65,97,129,193,257,385,513,769,1025,1537,2049,3073,4097,6145,8193,12289,16385,24577 }, DX[] = { 0,0,0,0,1,1,2,2,3,3,4,4,5,5,6,6,7,7,8,8,9,9,10,10,11,11,12,12,13,13 };
        static const uint8_t ORD[] = { 16,17,18,0,8,7,9,6,10,5,11,4,12,3,13,2,14,1,15 };
        for (int last = 0; !last;) {
            last = bits(1); int type = bits(2); if (dry) return true;
            if (type == 3) return false;
            if (type == 0) {
                hold = 0; have = 0;
                if (pos + 4 > len) return true;
                size_t n = d[pos] | d[pos + 1] << 8; if ((n ^ 0xFFFF) != (size_t)(d[pos + 2] | d[pos + 3] << 8)) return false;
                pos += 4; n = std::min({ n, len - pos, most - o.size() });
                o.insert(o.end(), d + pos, d + pos + n); pos += n; if (o.size() >= most) return true;
                continue;
            }
            Codes lc, dc; uint8_t l[320] = {};
            if (type == 1) {
                for (int i = 0; i < 288; i++) l[i] = i < 144 ? 8 : i < 256 ? 9 : i < 280 ? 7 : 8;
                build(lc, l, 288); for (int i = 0; i < 30; i++) l[i] = 5; build(dc, l, 30);
            } else {
                int nl = bits(5) + 257, nd = bits(5) + 1, nc = bits(4) + 4; if (dry) return true;
                if (nl > 286 || nd > 30) return false;
                for (int i = 0; i < nc; i++) l[ORD[i]] = bits(3);
                if (dry) return true;
                if (!build(lc, l, 19)) return false;
                memset(l, 0, sizeof l);
                for (int i = 0; i < nl + nd;) {
                    int s = code(lc); if (dry) return true;
                    if (s < 0) return false;
                    if (s < 16) { l[i++] = s; continue; }
                    int v = 0, n; if (s == 16) { if (!i) return false; v = l[i - 1]; n = 3 + bits(2); } else n = s == 17 ? 3 + bits(3) : 11 + bits(7);
                    if (dry) return true;
                    if (i + n > nl + nd) return false;
                    while (n--) l[i++] = v;
                }
                if (!l[256] || !build(lc, l, nl) || !build(dc, l + nl, nd)) return false;
            }
            for (;;) {
                int s = code(lc); if (dry) return true;
                if (s < 0) return false;
                if (s == 256) break;
                if (s < 256) { o.push_back(s); if (o.size() >= most) return true; continue; }
                if ((s -= 257) > 28) return false;
                int n = LB[s] + bits(LX[s]), t = code(dc); if (dry) return true;
                if (t < 0 || t > 29) return false;
                size_t far = DB[t] + bits(DX[t]); if (dry) return true;
                if (far > o.size()) return false;
                while (n--) { o.push_back(o[o.size() - far]); if (o.size() >= most) return true; }
            }
        }
        return true;
    }
};
static bool inflate(const uint8_t* d, size_t len, size_t most, Bytes& o)
{
    Inflate z{ d, len, 0, most }; z.o.reserve(std::min<size_t>(most, 1 << 16));
    bool ok = most == 0 || z.run(); o.swap(z.o); return ok;
}

// ---- rANS lanes ----------------------------------------------------------------------------------------------------
#ifdef COMPARE   // only for the comparison with pictures.cs: takes any data, so that random data tests every step
static const bool ANY = true;
#else
static const bool ANY = false;
#endif
static const u32 L = 1u << 24;
enum { IDLE, HDR0, HDR1, HDR2, PROC, DRAIN };
static bool legal_end(u32 x) { return x == L || x == L >> 8 || x == L >> 16; }
struct Lane {
    u32 p1 = 0, in = 0, out = 0, final = 0, thr[10]; int idx = 0, m = 0, state = IDLE, ab = 0, q = 0, eab = 0; uint8_t ib = 0;
    bool full = false, sym_full = false, hdr3 = false, flush = false, done = false, go = true;
    void model(int e, int qq)
    {
        m = (e * 16 + qq) * 10;
        for (int k = 0; k < 10; k++) thr[k] = 0x10000;
        for (int k = 1; k < e + 2; k++) thr[k] = KBase[m + k];
    }
    bool need() const { return !full && (state == HDR0 || state == HDR1 || state == HDR2 || (state == PROC && in > 0)); }
    u32 step(bool take, uint16_t* symbols)
    {
        u32 x = p1;
        if (take) { x = p1 << 8 | ib; full = false; in--; }
        sym_full = x > L && out != 0;
        p1 = x;
        if (sym_full) {
            u32 low = x & 0xFFFF; int seg = 0;
            for (int k = 1; k < 10; k++) if (low >= thr[k]) seg++;
            u32 dist = (low - KBase[m + seg] + KRn[m + seg]) & 0xFFFF;
            u32 sym = (((1u << seg) >> 1) + (((dist * KRf[m + seg] >> 15) >> KRs[m + seg]) & 0x1FF)) & 0x1FF;
            seg = 0; while (sym >> seg) seg++;
            u32 st = seg == 0 ? 0 : 1u << (seg - 1), f = KFreq[m + seg], cf = (KBase[m + seg] + f * (sym - st)) & 0xFFFF;
            if (cf == 0) { f = (f - 1) & 0xFFFF; cf = 1; }
            symbols[idx++] = (uint16_t)sym; out--;
            p1 = f * (x >> 16) + low - cf;
        }
        return x;
    }
    void next(u32 x)
    {
        if (!ANY && state == DRAIN && flush && x <= L && !legal_end(x)) bad();
        if (out == 0) { done = true; state = IDLE; final = p1; }
        else if (state == PROC && x != L) state = DRAIN;
        else { state = HDR0; if (flush) p1 = 0; }
    }
    void header(u32 target)
    {
        if (state == IDLE) { if (go) { go = false; state = HDR0; out = target; p1 = 0; } return; }
        if (!full) return;
        full = false;
        if (state == HDR0) {
            in = 0; state = HDR1; q = ib & 15; hdr3 = ib & 0x20; flush = ib & 0x10;
            eab = (ab - (ib >> 6)) & 15; if (eab > 8) bad();
        } else if (state == HDR1) {
            model(eab, q);
            if (hdr3) { in = ib; state = HDR2; } else { in = (u32)ib + 1; state = PROC; }
        } else { in = ((u32)ib << 8 | (in & 0xFF)) + 257; state = PROC; }
    }
};
static std::vector<uint16_t> decode_lanes(const Bytes& data, const int* alphabet, int n, int target)
{
    std::vector<uint16_t> sym((size_t)n * target); std::vector<Lane> lanes(n);
    for (int i = 0; i < n; i++) { lanes[i].ab = alphabet[i]; lanes[i].idx = i * target; lanes[i].model(0, 0); }
    u32 slots = 0, pending = (1u << n) - 1, needs = 0, full = 0; size_t pos = 0; long idle = 0;
    for (;;) {
        size_t before = pos, end = std::min(pos + 8, data.size()); bool moved = false;
        u32 blocked = full & slots, requests = needs & ~blocked;
        for (int i = 0; i < n && pos < end; i++) {
            if (!(requests >> i & 1)) continue;
            requests &= ~(1u << i); lanes[i].ib = data[pos++]; lanes[i].full = true;
        }
        u32 stalled = blocked | requests, pushes = full & ~stalled;
        slots |= pushes; needs &= stalled; full &= stalled;
        u32 run = pending & ~stalled;
        for (int i = 0; i < n; i++) {
            if (!(run >> i & 1)) continue;
            Lane& ln = lanes[i]; int old = ln.state;
            if (old == PROC) {
                bool take = ln.p1 < L; u32 x = ln.step(take, sym.data());
                if (ln.sym_full) full |= 1u << i;
                if (ln.in != 0 && !(ANY && ln.out == 0)) { if (take) needs |= 1u << i; continue; }
                ln.next(x);
            } else if (old == DRAIN) {
                u32 x = ln.step(false, sym.data());
                if (ln.sym_full) full |= 1u << i;
                if (x > L && !(ANY && ln.out == 0)) continue;
                ln.next(x);
            } else { ln.sym_full = false; ln.header(target); }
            if (ln.state != old) moved = true;
            if (ln.done && !ln.sym_full) pending &= ~(1u << i);
            if (ln.need()) needs |= 1u << i;
        }
        if ((slots & pending) == pending) slots = 0;
        if (!pending) break;
        idle = moved || pos != before || pushes ? 0 : idle + 1;
        if (idle > 64) bad();
    }
    if (!ANY) for (Lane& ln : lanes) if (!legal_end(ln.final)) bad();
    for (int l = 0; l < n; l++)
        for (int k = 0, lim = 1 << (alphabet[l] + 1); k < target; k++) {
            uint16_t& s = sym[(size_t)l * target + k];
            if (ANY) s &= lim - 1; else if (s >= lim) bad();
        }
    return sym;
}

// ---- BC7 -----------------------------------------------------------------------------------------------------------
static const int Subsets[] = { 3,2,3,2,1,1,1,2 }, ChannelBits[8][4] = { {4,4,4,0},{6,6,6,0},{5,5,5,0},{7,7,7,0},{5,5,5,6},{7,7,7,8},{7,7,7,7},{5,5,5,5} },
    IndexBits[8][2] = { {3,0},{3,0},{2,0},{2,0},{3,2},{2,2},{4,0},{2,0} }, PartitionBits[] = { 4,6,6,6,0,0,0,6 },
    W2[] = { 0,21,43,64 }, W3[] = { 0,9,18,27,37,46,55,64 }, W4[] = { 0,4,9,13,17,21,26,30,34,38,43,47,51,55,60,64 },
    AlphabetBits[] = { 3,3,7,7,7,7,7,6,6,4,5,7,7,7,7,4 }, AlphabetBits1[] = { 7,7,4,5,4,4,5,4,7,7,7,7 }, Widths1[] = { 5,6,5,5,6,5 }, IndexLanes[2][4] = { {11,12,13,14},{6,7,8,10} };
struct State { int subsets = 0; uint8_t ep[24] = {}, ix[32] = {}; };
static bool has_p(int mode) { return mode == 0 || mode == 1 || mode == 3 || mode == 6 || mode == 7; }
static void precision(int mode, int rotation, int* p)
{
    for (int k = 0; k < 4; k++) p[k] = ChannelBits[mode][k];
    if (rotation) std::swap(p[3], p[rotation - 1]); else if (has_p(mode)) p[0]++;
}
static int anchors_of(int mode, int part)
{
    if (Subsets[mode] == 2) return 1 | 1 << Anchor2[part];
    if (Subsets[mode] == 3) return 1 | 1 << Anchor3A[part] | 1 << Anchor3B[part];
    return 1;
}
static void put(uint8_t* o, int& at, u32 v, int n) { for (int k = 0; k < n; k++, at++) if (at < 128 && (v >> k & 1)) o[at >> 3] |= 1 << (at & 7); }
static u32 take(const uint8_t* b, int& at, int n) { u32 v = 0; for (int k = 0; k < n; k++, at++) if (at < 128 && (b[at >> 3] >> (at & 7) & 1)) v |= 1u << k; return v; }
static void pack(int mode, int part, int rotation, int sel, const State& st, uint8_t* o)
{
    int subsets = Subsets[mode], at = 0, prec[4], order[4] = { 0,1,2,3 };
    precision(mode, rotation, prec);
    if (rotation) { order[3] = rotation - 1; order[rotation - 1] = 3; }
    put(o, at, 1u << mode, mode + 1); put(o, at, part, PartitionBits[mode]);
    if (mode == 4 || mode == 5) put(o, at, rotation, 2);
    if (mode == 4) put(o, at, sel, 1);
    for (int ch : order) {
        int p = prec[ch]; if (!p) continue;
        int drop = ch == 0 && has_p(mode) ? 1 : 0;
        for (int e = 0; e < 2 * subsets; e++) put(o, at, (u32)(st.ep[e / 2 * 8 + 2 * ch + e % 2] >> (8 - p)) >> drop, p - drop);
    }
    if (mode == 1) for (int r = 0; r < subsets; r++) put(o, at, st.ep[r * 8] >> (8 - prec[0]) & 1, 1);
    else if (has_p(mode)) for (int e = 0; e < 2 * subsets; e++) put(o, at, st.ep[e / 2 * 8 + e % 2] >> (8 - prec[0]) & 1, 1);
    int anchors = anchors_of(mode, part);
    for (int k = 0; k < (mode == 4 || mode == 5 ? 2 : 1); k++) {
        int s = mode == 4 ? 1 - k : k, b = IndexBits[mode][s];
        for (int p = 0; p < 16; p++) put(o, at, st.ix[s * 16 + p] >> (4 - b), b - (anchors >> p & 1));
    }
}
static int rep(int top, int p) { return p >= 8 ? top : top | top >> p; }
static void bc7(const uint8_t* b, u32* px)
{
    int low = b[0], mode = 0;
    if (!low) { std::fill(px, px + 16, 0); return; }
    while (!(low >> mode & 1)) mode++;
    int at = mode + 1, part = take(b, at, PartitionBits[mode]), rotation = 0, sel = 0, subsets = Subsets[mode];
    if (mode == 4 || mode == 5) rotation = take(b, at, 2);
    if (mode == 4) sel = take(b, at, 1);
    int raw[24] = {}, ix[32] = {}, pb[6] = {}; bool hp = has_p(mode);
    for (int ch = 0; ch < 4; ch++) for (int e = 0; e < 2 * subsets; e++) raw[e / 2 * 8 + 2 * ch + e % 2] = take(b, at, ChannelBits[mode][ch]);
    if (mode == 1) for (int r = 0; r < 2; r++) pb[2 * r] = pb[2 * r + 1] = take(b, at, 1);
    else if (hp) for (int e = 0; e < 2 * subsets; e++) pb[e] = take(b, at, 1);
    for (int r = 0; r < subsets; r++) for (int ch = 0; ch < 4; ch++) for (int k = 0; k < 2; k++) {
        int i = r * 8 + 2 * ch + k, n = ChannelBits[mode][ch], v = raw[i];
        if (!n) { raw[i] = 255; continue; }
        if (hp) { v = v << 1 | pb[2 * r + k]; n++; }
        raw[i] = rep(v << (8 - n), n);
    }
    int anchors = anchors_of(mode, part), sets = IndexBits[mode][1] ? 2 : 1;
    for (int s = 0; s < sets; s++) for (int p = 0; p < 16; p++) ix[s * 16 + p] = take(b, at, IndexBits[mode][s] - (anchors >> p & 1));
    for (int p = 0; p < 16; p++) {
        int row = subsets == 3 ? Part3[part] >> (2 * p) & 3 : subsets == 2 ? Part2[part] >> (2 * p) & 3 : 0;
        int cs = 0, al = sets == 2 ? 1 : 0, v[4]; if (sel) { cs = 1; al = 0; }
        for (int ch = 0; ch < 4; ch++) {
            int s = ch == 3 ? al : cs, bits = IndexBits[mode][s], w = (bits == 2 ? W2 : bits == 3 ? W3 : W4)[ix[s * 16 + p]];
            v[ch] = (raw[row * 8 + 2 * ch] * (64 - w) + raw[row * 8 + 2 * ch + 1] * w + 32) >> 6;
        }
        if (rotation) std::swap(v[3], v[rotation - 1]);
        px[p] = (u32)v[3] << 24 | v[0] << 16 | v[1] << 8 | v[2];
    }
}
static void bc1(const uint8_t* d, u32* px, bool always4)
{
    int c0 = d[0] | d[1] << 8, c1 = d[2] | d[3] << 8; u32 idx = U32(d + 4), pal[4], p2 = 0, p3 = 0, op = 255u << 24;
    auto c565 = [](int c) { int r = c >> 11 & 31, g = c >> 5 & 63, b = c & 31; return std::array<int, 3>{ r << 3 | r >> 2, g << 2 | g >> 4, b << 3 | b >> 2 }; };
    auto a = c565(c0), b = c565(c1); bool four = c0 > c1 || always4;
    for (int k = 0; k < 3; k++) {
        p2 = p2 << 8 | (four ? (2 * a[k] + b[k] + 1) / 3 : (a[k] + b[k]) / 2);
        p3 = p3 << 8 | (four ? (a[k] + 2 * b[k] + 1) / 3 : 0);
    }
    pal[0] = op | a[0] << 16 | a[1] << 8 | a[2]; pal[1] = op | b[0] << 16 | b[1] << 8 | b[2]; pal[2] = op | p2; pal[3] = (four ? op : 0) | p3;
    for (int p = 0; p < 16; p++) px[p] = pal[idx >> (2 * p) & 3];
}
static void bc3(const uint8_t* d, u32* px)
{
    bc1(d + 8, px, true);
    int a0 = d[0], a1 = d[1]; u64 bits = U64(d) >> 16;
    for (int p = 0; p < 16; p++) {
        int i = bits >> (3 * p) & 7, a;
        if (i == 0) a = a0; else if (i == 1) a = a1;
        else if (a0 > a1) a = ((8 - i) * a0 + (i - 1) * a1) / 7;
        else a = i == 6 ? 0 : i == 7 ? 255 : ((6 - i) * a0 + (i - 1) * a1) / 5;
        px[p] = (px[p] & 0xFFFFFF) | (u32)a << 24;
    }
}

// ---- BCPack blocks -------------------------------------------------------------------------------------------------
static int unzig(int v) { return v & 1 ? -((v + 1) >> 1) : v >> 1; }
static int inter(int even, int odd) { int o = 0; for (int k = 0; k < 4; k++) o |= (even >> k & 1) << (2 * k) | (odd >> k & 1) << (2 * k + 1); return o; }
static int endpoint_lane(int subsets, int row, int ch)
{
    if (row < 2 && ch == 3 && subsets == 3) return -1;
    if (row == 0) return 2 + ch;
    if (row == 1) return 6 + ch;
    if (ch == 0) return 10;
    if (ch == 1 && subsets == 3) return 5;
    if (ch == 2 && subsets == 3) return 9;
    return -1;
}
static Bytes unpack7(const Bytes& data, int size)
{
    int n = size / 16, target = n * 2; auto sym = decode_lanes(data, AlphabetBits, 16, target);
    static const State zero; static std::vector<State> dict;
    if (dict.empty()) {
        dict.resize(255);
        for (int k = 0; k < 255; k++) {
            State& s = dict[k]; s.subsets = 1;
            for (int j = 0; j < 8; j++) s.ep[j] = Dict[k * 24 + j];
            for (int j = 0; j < 16; j++) { s.ix[2 * j] = Dict[k * 24 + 8 + j] & 15; s.ix[2 * j + 1] = Dict[k * 24 + 8 + j] >> 4; }
        }
    }
    std::vector<State> hist(256); Bytes o(size); int prec[4];
    auto S = [&](int lane, int at) -> int { return sym[(size_t)lane * target + at]; };
    for (int i = 0; i < n; i++) {
        int d = inter(S(0, 2 * i), S(0, 2 * i + 1)), xr = inter(S(1, 2 * i), S(1, 2 * i + 1)), er = (xr + unzig(d)) & 255;
        int cv = Control[(S(15, 2 * i + 1) & 15) << 5 | (S(15, 2 * i) & 31)];
        if (cv == 0xFFFF) { if (ANY) cv = 0; else bad(); }
        int mode = cv & 7, part = cv >> 3 & 63, rotation = cv >> 9 & 3, sel = cv >> 11 & 1, subsets = Subsets[mode];
        const State &es = er == 0 ? zero : er <= i ? hist[(i - er) & 255] : dict[er - i - 1], &xs = xr == 0 ? zero : xr <= i ? hist[(i - xr) & 255] : dict[xr - i - 1];
        State st; st.subsets = subsets; precision(mode, rotation, prec);
        int common = std::min(subsets, es.subsets);
        for (int ch = 0; ch < 4; ch++) {
            int p = prec[ch]; if (!p) continue;
            for (int row = 0; row < subsets; row++) {
                int from = row < common ? row : 0, ln = endpoint_lane(subsets, row, ch);
                for (int e = 0; e < 2; e++) {
                    int res = ln >= 0 ? unzig(S(ln, 2 * i + e)) : 0;
                    st.ep[row * 8 + 2 * ch + e] = (uint8_t)((((es.ep[from * 8 + 2 * ch + e] >> (8 - p)) + res) & (0xFF >> (8 - p))) << (8 - p));
                }
            }
        }
        for (int set = 0; set < 2; set++) {
            int b = IndexBits[mode][set]; if (!b) continue;
            for (int row = 0; row < 4; row++) for (int half = 0; half < 2; half++) {
                int v = S(IndexLanes[set][row], 2 * i + half) & 0xFF, even = 0, odd = 0;
                for (int k = 0; k < 4; k++) { even |= (v >> (2 * k) & 1) << k; odd |= (v >> (2 * k + 1) & 1) << k; }
                for (int h = 0; h < 2; h++) {
                    int p = 4 * row + 2 * half + h, res = unzig((row < 3) == (h == 0) ? odd : even);
                    st.ix[set * 16 + p] = (uint8_t)((((xs.ix[set * 16 + p] >> (4 - b)) + res) & (15 >> (4 - b))) << (4 - b));
                }
            }
        }
        pack(mode, part, rotation, sel, st, &o[i * 16]);
        hist[i & 255] = st;
    }
    return o;
}
static int hex(const char* s, int n) { return (int)strtol(string(s, n).c_str(), nullptr, 16); }
static Bytes unpack1(const Bytes& data, int size)
{
    int n = size / 8; auto sym = decode_lanes(data, AlphabetBits1, 12, n);
    static const int to_line[] = { 0,3,1,2 }, to_code[] = { 0,2,3,1 };
    int fields[256][6] = {}, past[256][16] = {}, e[6], e2[16]; Bytes o(size);
    for (int s = 0; s < 256; s++) {
        if (s) for (int k = 0; k < 6; k++) fields[s][k] = hex(Window1 + s * 12 + 2 * k, 2);
        for (int k = 0; k < 16; k++) past[s][k] = hex(History1 + s * 8 + k / 2, 1) >> (k % 2 == 0 ? 2 : 0) & 3;
    }
    auto S = [&](int lane, int at) -> int { return sym[(size_t)lane * n + at]; };
    for (int i = 0; i < n; i++) {
        int x = S(1, i), d = (x + unzig(S(0, i))) & 255; u32 w = 0;
        for (int k = 0; k < 6; k++) e[k] = ((d == 0 ? 0 : fields[(i - d) & 255][k]) + unzig(S(2 + k, i))) & ((1 << Widths1[k]) - 1);
        for (int q = 0; q < 4; q++) for (int k = 0; k < 4; k++) {
            int p = 4 * (q / 2 * 2 + k / 2) + q % 2 * 2 + k % 2;
            int v = (to_line[Quads1[S(8 + q, i) * 4 + k] - '0'] + (x == 0 ? 0 : past[(i - x) & 255][p])) & 3;
            e2[p] = v; w |= (u32)to_code[v] << (2 * p);
        }
        memcpy(fields[i & 255], e, sizeof e); memcpy(past[i & 255], e2, sizeof e2);
        int c0 = e[0] << 11 | e[1] << 5 | e[2], c1 = e[3] << 11 | e[4] << 5 | e[5];
        uint8_t* b = &o[8 * i]; b[0] = c0; b[1] = c0 >> 8; b[2] = c1; b[3] = c1 >> 8;
        for (int k = 0; k < 4; k++) b[4 + k] = w >> (8 * k);
    }
    return o;
}

// ---- the picture file ----------------------------------------------------------------------------------------------
struct Picture { int w = 0, h = 0; std::vector<u32> px; };   // A, R, G, B from the top bits down
class Pictures {
    File file; std::vector<u32> ent; std::vector<int64_t> start; std::unordered_map<u64, std::array<u32, 3>> tex; int last = -1, last_elem = 0; Bytes last_bytes;
    const Bytes& chunk(int i, int elem)
    {
        if (i == last && elem == last_elem) return last_bytes;
        int64_t off = (int64_t)(ent[2 * i] & 0x3FFFFFF) << 8, end = (int64_t)(ent[2 * i + 2] & 0x3FFFFFF) << 8, size = start[i + 1] - start[i];
        if (size < 0 || size > (64 << 20)) bad();
        int codec = ent[2 * i] >> 24 & 0x3C; Bytes raw = file.read(off, end - off), o;
        if (codec == 0) { if ((int64_t)raw.size() < size) bad(); raw.resize(size); o.swap(raw); }
        else if (codec == 0x20) { if (raw.size() < 2 || !inflate(&raw[2], raw.size() - 2, size, o) || (int64_t)o.size() != size) bad(); }
        else if (codec == 0x1C && elem == 16 && size % 16 == 0) o = unpack7(raw, (int)size);
        else if (codec == 0x04 && elem == 8 && size % 8 == 0) o = unpack1(raw, (int)size);
        else bad("packed in a way this program does not know");
        last = i; last_elem = elem; last_bytes.swap(o); return last_bytes;
    }
public:
    explicit Pictures(const fs::path& p) : file(p)
    {
        const char* no = "not a picture file this program knows";
        Bytes h = file.read(0, 24); int64_t n = U32(&h[4]);
        if (U32(&h[0]) != 0x35534452 || n < 2 || n > (1 << 22)) bad(no);
        Bytes t = file.read(24, n * 8); ent.resize(n * 2); start.resize(n);
        for (int64_t i = 0; i < n; i++) {
            u32 a = ent[2 * i] = U32(&t[8 * i]), b = ent[2 * i + 1] = U32(&t[8 * i + 4]);
            start[i] = ((int64_t)(a >> 30) | (int64_t)(b & 0xFFFFF) << 2) << 12;
        }
        int64_t at = (int64_t)U32(&h[16]) << 8; Bytes e = file.read(at, 16); int64_t c = U32(&e[8]);
        if (U32(&e[0]) != 0x46505445 || c <= 0 || c > (1 << 21)) bad(no);
        Bytes x = file.read(at + 16, c * 24);
        for (int64_t i = 0; i < c; i++) tex[U64(&x[16 * c + 8 * i])] = { U32(&x[16 * i]), U32(&x[16 * i + 4]), U32(&x[16 * i + 8]) };
    }
    std::vector<u64> keys() const { std::vector<u64> o; for (auto& t : tex) o.push_back(t.first); std::sort(o.begin(), o.end()); return o; }
    Picture load(u64 key)
    {
        const char* no = "a kind of picture this program does not know";
        auto it = tex.find(key); if (it == tex.end()) bad("not in the picture file");
        const auto& t = it->second;
        int w = (t[0] & 0x3FFF) + 1, h = (t[0] >> 14 & 0x3FFF) + 1, non_tail = t[1] & 7, mips = std::max((int)(t[0] >> 28) + non_tail, 1);
        int dxgi = (t[1] & 0x3FF) >> 3, tile = t[1] >> 24 & 15, elem;
        if (dxgi >= 70 && dxgi <= 72) elem = 8; else if ((dxgi >= 76 && dxgi <= 78) || (dxgi >= 97 && dxgi <= 99)) elem = 16; else bad(no);
        if ((t[1] >> 21 & 3) != 1 || (t[1] >> 10 & 0x7FF) != 0 || tile > 3 || w > 4096 || h > 4096) bad(no);
        string pat = elem == 8 ? (tile == 0 ? "xyxxyyxyxyxyx" : "xyyxxyxyx") : (tile == 0 ? "xyxyyxyxyxyx" : "yyxxyxyx");
        int xs = (int)std::count(pat.begin(), pat.end(), 'x'), tl = (int)pat.size(), bw = 1 << xs, bh = 1 << (tl - xs), max_tail = tile == 0 ? 12 : 8;
        int64_t tile_bytes = (int64_t)bw * bh * elem, pos = 0; int tail = mips;
        auto bl = [](int v, int i) { return (std::max(v >> i, 1) + 3) / 4; };
        for (int i = non_tail; i < mips; i++) if (bl(w, i) <= bw / 2 && bl(h, i) <= bh && mips - i <= max_tail) { tail = i; break; }
        int ox = 0, oy = 0, pw = bw, ph = bh; int64_t len = tile_bytes;
        if (tail == 0) {
            int slot = max_tail - 1, at = slot > 6 ? 16 << slot : slot << 8;
            for (int b = 0; b < 8; b++) { oy |= (at >> 8 >> (2 * b) & 1) << b; ox |= (at >> 8 >> (2 * b + 1) & 1) << b; }
            ox *= 64 / elem; oy *= 4;
        } else {
            if (tail < mips) pos = tile_bytes;
            for (int i = tail - 1; i >= 0; i--) {
                int nx = (bl(w, i) + bw - 1) / bw, ny = (bl(h, i) + bh - 1) / bh; len = nx * ny * tile_bytes;
                if (i == 0) { pw = nx * bw; ph = ny * bh; } else pos += len;
            }
        }
        if (len > (64 << 20)) bad();
        Bytes g(len); int64_t from = ((int64_t)(t[2] & 0x1FFFFF) << 12) + pos;
        for (int64_t got = 0; got < len;) {
            int64_t i = std::upper_bound(start.begin(), start.end(), from + got) - start.begin() - 1;
            if (i < 0 || i + 1 >= (int64_t)start.size()) bad();
            const Bytes& c = chunk((int)i, elem); int64_t skip = from + got - start[i], n = std::min(len - got, (int64_t)c.size() - skip);
            if (n <= 0) bad();
            memcpy(&g[got], &c[skip], n); got += n;
        }
        int cw = (w + 3) / 4, ch = (h + 3) / 4; if (ox + cw > pw || oy + ch > ph) bad();
        Picture o; o.w = w; o.h = h; o.px.resize((size_t)w * h); u32 px[16];
        for (int64_t i = 0; i < len / elem; i++) {
            int x = 0, y = 0, xi = 0, yi = 0, j = i & ((1 << tl) - 1), k = (int)(i >> tl);
            for (int b = 0; b < tl; b++) if (pat[b] == 'x') x |= (j >> b & 1) << xi++; else y |= (j >> b & 1) << yi++;
            x += k % (pw / bw) * bw - ox; y += k / (pw / bw) * bh - oy;
            if (x < 0 || y < 0 || x >= cw || y >= ch) continue;
            const uint8_t* b = &g[i * elem];
            if (dxgi >= 97) bc7(b, px); else if (elem == 16) bc3(b, px); else bc1(b, px, false);
            for (int p = 0; p < 16; p++) { int gx = x * 4 + p % 4, gy = y * 4 + p / 4; if (gx < w && gy < h) o.px[(size_t)gy * w + gx] = px[p]; }
        }
        return o;
    }
};
static u64 name64(const string& name)
{
    auto rotl = [](u64 x, int r) { return x << r | x >> (64 - r); };
    auto fmix = [](u64 k) { k ^= k >> 33; k *= 0xff51afd7ed558ccdULL; k ^= k >> 33; k *= 0xc4ceb9fe1a85ec53ULL; return k ^ k >> 33; };
    Bytes d; for (char c : name) d.push_back(c >= 'A' && c <= 'Z' ? c + 32 : c);
    const u64 c1 = 0x87c37b91114253d5ULL, c2 = 0x4cf5ad432745937fULL; u64 h1 = 0, h2 = 0, k1, k2; int len = (int)d.size(), nb = len / 16;
    for (int i = 0; i < nb; i++) {
        k1 = U64(&d[16 * i]); k2 = U64(&d[16 * i + 8]);
        h1 ^= rotl(k1 * c1, 31) * c2; h1 = rotl(h1, 27); h1 += h2; h1 = h1 * 5 + 0x52dce729;
        h2 ^= rotl(k2 * c2, 33) * c1; h2 = rotl(h2, 31); h2 += h1; h2 = h2 * 5 + 0x38495ab5;
    }
    k1 = k2 = 0;
    for (int i = len - 1; i >= nb * 16; i--) if (i - nb * 16 >= 8) k2 = k2 << 8 | d[i]; else k1 = k1 << 8 | d[i];
    h2 ^= rotl(k2 * c2, 33) * c1; h1 ^= rotl(k1 * c1, 31) * c2;
    h1 ^= (u64)len; h2 ^= (u64)len; h1 += h2; h2 += h1; h1 = fmix(h1); h2 = fmix(h2);
    return h1 + h2;
}
static u64 key_of(const string& s) { return s[0] == '#' ? strtoull(s.c_str() + 1, nullptr, 16) : name64(s); }

// ---- smaller, and a JPEG -------------------------------------------------------------------------------------------
// To w x h on a plain colour, with a cubic filter as wide as the picture shrinks. Three floats (R, G, B) a pixel.
static std::vector<float> resize(const Picture& s, int w, int h, u32 rgb)
{
    float back[3] = { (float)(rgb >> 16 & 255), (float)(rgb >> 8 & 255), (float)(rgb & 255) };
    std::vector<float> in((size_t)s.w * s.h * 3), mid((size_t)w * s.h * 3), out((size_t)w * h * 3);
    for (size_t i = 0; i < s.px.size(); i++) { float a = (s.px[i] >> 24) / 255.f; for (int c = 0; c < 3; c++) in[3 * i + c] = (s.px[i] >> (16 - 8 * c) & 255) * a + back[c] * (1 - a); }
    auto pass = [](const std::vector<float>& a, std::vector<float>& b, int from, int to, int others, int step, int other_step, int step_out, int other_out) {
        double scale = (double)from / to, wide = std::max(scale, 1.0);
        for (int x = 0; x < to; x++) {
            double mid = (x + .5) * scale - .5, sum = 0; int lo = (int)std::ceil(mid - 2 * wide), hi = (int)std::floor(mid + 2 * wide); std::vector<double> f;
            for (int i = lo; i <= hi; i++) { double t = std::fabs(i - mid) / wide, v = t < 1 ? 1.5 * t * t * t - 2.5 * t * t + 1 : t < 2 ? -.5 * t * t * t + 2.5 * t * t - 4 * t + 2 : 0; f.push_back(v); sum += v; }
            for (int y = 0; y < others; y++) for (int c = 0; c < 3; c++) {
                double v = 0;
                for (int i = lo; i <= hi; i++) v += f[i - lo] * a[3 * ((size_t)std::clamp(i, 0, from - 1) * step + (size_t)y * other_step) + c];
                b[3 * ((size_t)x * step_out + (size_t)y * other_out) + c] = (float)(v / sum);
            }
        }
    };
    pass(in, mid, s.w, w, s.h, 1, s.w, 1, w);
    pass(mid, out, s.h, h, w, w, 1, w, 1);
    for (float& v : out) v = std::clamp(v, 0.f, 255.f);
    return out;
}
// Baseline JPEG with the standard tables (ITU T.81, Annex K), colours at half the size.
static Bytes jpeg(const std::vector<float>& rgb, int w, int h, int quality)
{
    static const uint8_t ZZ[64] = { 0,1,8,16,9,2,3,10,17,24,32,25,18,11,4,5,12,19,26,33,40,48,41,34,27,20,13,6,7,14,21,28,35,42,49,56,57,50,43,36,29,22,15,23,30,37,44,51,58,59,52,45,38,31,39,46,53,60,61,54,47,55,62,63 };
    static const uint8_t Q[2][64] = { { 16,11,10,16,24,40,51,61,12,12,14,19,26,58,60,55,14,13,16,24,40,57,69,56,14,17,22,29,51,87,80,62,18,22,37,56,68,109,103,77,24,35,55,64,81,104,113,92,49,64,78,87,103,121,120,101,72,92,95,98,112,100,103,99 },
        { 17,18,24,47,99,99,99,99,18,21,26,66,99,99,99,99,24,26,56,99,99,99,99,99,47,66,99,99,99,99,99,99,99,99,99,99,99,99,99,99,99,99,99,99,99,99,99,99,99,99,99,99,99,99,99,99,99,99,99,99,99,99,99,99 } };
    static const uint8_t N[4][16] = { { 0,1,5,1,1,1,1,1,1 }, { 0,3,1,1,1,1,1,1,1,1,1 }, { 0,2,1,3,3,2,4,3,5,5,4,4,0,0,1,0x7d }, { 0,2,1,2,4,4,3,4,7,5,4,4,0,1,2,0x77 } };
    static const uint8_t DCV[12] = { 0,1,2,3,4,5,6,7,8,9,10,11 };
    static const uint8_t ACV[2][162] = { { 0x01,0x02,0x03,0x00,0x04,0x11,0x05,0x12,0x21,0x31,0x41,0x06,0x13,0x51,0x61,0x07,0x22,0x71,0x14,0x32,0x81,0x91,0xa1,0x08,0x23,0x42,0xb1,0xc1,0x15,0x52,0xd1,0xf0,0x24,0x33,0x62,0x72,0x82,0x09,0x0a,0x16,0x17,0x18,0x19,0x1a,0x25,0x26,0x27,0x28,0x29,0x2a,0x34,0x35,0x36,0x37,0x38,0x39,0x3a,0x43,0x44,0x45,0x46,0x47,0x48,0x49,0x4a,0x53,0x54,0x55,0x56,0x57,0x58,0x59,0x5a,0x63,0x64,0x65,0x66,0x67,0x68,0x69,0x6a,0x73,0x74,0x75,0x76,0x77,0x78,0x79,0x7a,0x83,0x84,0x85,0x86,0x87,0x88,0x89,0x8a,0x92,0x93,0x94,0x95,0x96,0x97,0x98,0x99,0x9a,0xa2,0xa3,0xa4,0xa5,0xa6,0xa7,0xa8,0xa9,0xaa,0xb2,0xb3,0xb4,0xb5,0xb6,0xb7,0xb8,0xb9,0xba,0xc2,0xc3,0xc4,0xc5,0xc6,0xc7,0xc8,0xc9,0xca,0xd2,0xd3,0xd4,0xd5,0xd6,0xd7,0xd8,0xd9,0xda,0xe1,0xe2,0xe3,0xe4,0xe5,0xe6,0xe7,0xe8,0xe9,0xea,0xf1,0xf2,0xf3,0xf4,0xf5,0xf6,0xf7,0xf8,0xf9,0xfa },
        { 0x00,0x01,0x02,0x03,0x11,0x04,0x05,0x21,0x31,0x06,0x12,0x41,0x51,0x07,0x61,0x71,0x13,0x22,0x32,0x81,0x08,0x14,0x42,0x91,0xa1,0xb1,0xc1,0x09,0x23,0x33,0x52,0xf0,0x15,0x62,0x72,0xd1,0x0a,0x16,0x24,0x34,0xe1,0x25,0xf1,0x17,0x18,0x19,0x1a,0x26,0x27,0x28,0x29,0x2a,0x35,0x36,0x37,0x38,0x39,0x3a,0x43,0x44,0x45,0x46,0x47,0x48,0x49,0x4a,0x53,0x54,0x55,0x56,0x57,0x58,0x59,0x5a,0x63,0x64,0x65,0x66,0x67,0x68,0x69,0x6a,0x73,0x74,0x75,0x76,0x77,0x78,0x79,0x7a,0x82,0x83,0x84,0x85,0x86,0x87,0x88,0x89,0x8a,0x92,0x93,0x94,0x95,0x96,0x97,0x98,0x99,0x9a,0xa2,0xa3,0xa4,0xa5,0xa6,0xa7,0xa8,0xa9,0xaa,0xb2,0xb3,0xb4,0xb5,0xb6,0xb7,0xb8,0xb9,0xba,0xc2,0xc3,0xc4,0xc5,0xc6,0xc7,0xc8,0xc9,0xca,0xd2,0xd3,0xd4,0xd5,0xd6,0xd7,0xd8,0xd9,0xda,0xe2,0xe3,0xe4,0xe5,0xe6,0xe7,0xe8,0xe9,0xea,0xf2,0xf3,0xf4,0xf5,0xf6,0xf7,0xf8,0xf9,0xfa } };
    static double cosines[8][8]; static bool ready = false;
    if (!ready) { for (int u = 0; u < 8; u++) for (int x = 0; x < 8; x++) cosines[u][x] = std::cos((2 * x + 1) * u * 3.14159265358979323846 / 16) * (u ? .5 : .35355339059327376); ready = true; }
    Bytes o; auto two = [&](int v) { o.push_back(v >> 8); o.push_back(v); };
    int scale = quality < 50 ? 5000 / quality : 200 - 2 * quality, q[2][64];
    for (int t = 0; t < 2; t++) for (int i = 0; i < 64; i++) q[t][i] = std::clamp((Q[t][i] * scale + 50) / 100, 1, 255);
    two(0xFFD8); two(0xFFE0); two(16); for (int v : { 0x4A, 0x46, 0x49, 0x46, 0, 1, 1, 0, 0, 1, 0, 1, 0, 0 }) o.push_back(v);
    for (int t = 0; t < 2; t++) { two(0xFFDB); two(67); o.push_back(t); for (int i = 0; i < 64; i++) o.push_back(q[t][ZZ[i]]); }
    two(0xFFC0); two(17); o.push_back(8); two(h); two(w); for (int v : { 3, 1, 0x22, 0, 2, 0x11, 1, 3, 0x11, 1 }) o.push_back(v);
    struct Code { uint16_t v; uint8_t n; }; static Code codes[4][256];   // DC and AC of the brightness, DC and AC of the colours
    for (int t = 0; t < 4; t++) {
        bool ac = t & 1; int colour = t >> 1; const uint8_t *count = N[(ac ? 2 : 0) + colour], *val = ac ? ACV[colour] : DCV; int n = ac ? 162 : 12;
        two(0xFFC4); two(19 + n); o.push_back((ac ? 0x10 : 0) | colour); o.insert(o.end(), count, count + 16); o.insert(o.end(), val, val + n);
        for (int l = 1, c = 0, k = 0; l <= 16; l++, c <<= 1) for (int i = 0; i < count[l - 1]; i++) codes[t][val[k++]] = { (uint16_t)c++, (uint8_t)l };
    }
    two(0xFFDA); two(12); for (int v : { 3, 1, 0, 2, 0x11, 3, 0x11, 0, 63, 0 }) o.push_back(v);
    u32 hold = 0; int have = 0;
    auto bits = [&](u32 v, int n) { hold = hold << n | v; have += n; while (have >= 8) { uint8_t b = hold >> (have - 8); o.push_back(b); if (b == 0xFF) o.push_back(0); have -= 8; } hold &= (1u << have) - 1; };
    auto value = [&](int v, int n) { bits(v < 0 ? v + (1 << n) - 1 : v, n); };
    auto size = [](int v) { int n = 0; for (v = std::abs(v); v; v >>= 1) n++; return n; };
    int dc[3] = {};
    auto block = [&](const double* s, int comp) {
        int colour = comp ? 1 : 0, c[64]; double t[64];
        for (int y = 0; y < 8; y++) for (int u = 0; u < 8; u++) { t[8 * y + u] = 0; for (int x = 0; x < 8; x++) t[8 * y + u] += s[8 * y + x] * cosines[u][x]; }
        for (int v = 0; v < 8; v++) for (int u = 0; u < 8; u++) { double r = 0; for (int y = 0; y < 8; y++) r += t[8 * y + u] * cosines[v][y]; c[8 * v + u] = std::clamp((int)std::lround(r / q[colour][8 * v + u]), -1023, 1023); }
        int d = c[0] - dc[comp], n = size(d); dc[comp] = c[0];
        Code k = codes[2 * colour][n]; bits(k.v, k.n); if (n) value(d, n);
        int run = 0;
        for (int i = 1; i < 64; i++) {
            int v = c[ZZ[i]]; if (!v) { run++; continue; }
            for (; run > 15; run -= 16) { k = codes[2 * colour + 1][0xF0]; bits(k.v, k.n); }
            n = size(v); k = codes[2 * colour + 1][run << 4 | n]; bits(k.v, k.n); value(v, n); run = 0;
        }
        if (run) { k = codes[2 * colour + 1][0]; bits(k.v, k.n); }
    };
    for (int my = 0; my < h; my += 16) for (int mx = 0; mx < w; mx += 16) {
        double y[4][64], cb[64] = {}, cr[64] = {};
        for (int j = 0; j < 16; j++) for (int i = 0; i < 16; i++) {
            const float* p = &rgb[3 * ((size_t)std::min(my + j, h - 1) * w + std::min(mx + i, w - 1))]; double r = p[0], g = p[1], b = p[2]; int at = j / 2 * 8 + i / 2;
            y[j / 8 * 2 + i / 8][j % 8 * 8 + i % 8] = .299 * r + .587 * g + .114 * b - 128;
            cb[at] += (-.168735892 * r - .331264108 * g + .5 * b) / 4; cr[at] += (.5 * r - .418687589 * g - .081312411 * b) / 4;
        }
        for (auto& b : y) block(b, 0);
        block(cb, 1); block(cr, 2);
    }
    if (have) bits((1u << (8 - have)) - 1, 8 - have);
    two(0xFFD9); return o;
}

// ---- texts ---------------------------------------------------------------------------------------------------------
// Takes the game's marks (~...~) out and makes one line of it. most: the highest character that counts as a gap.
static string clean(string s, bool names)
{
    auto swap = [&](const string& a, const string& b) { for (size_t p = 0; (p = s.find(a, p)) != string::npos; p += b.size()) s.replace(p, a.size(), b); };
    if (names) swap("~n~", " ");
    for (size_t p; (p = s.find('~')) != string::npos;) { size_t e = s.find('~', p + 1); if (e == string::npos) break; s.erase(p, e - p + 1); }
    swap("\xC2\xA0", " "); swap("\xE2\x80\xAF", " ");
    string o; bool gap = false;
    for (unsigned char c : s) { if (c < 0x20 || (names && c == 0x20)) { if (!gap) o += ' '; gap = true; } else { o += c; gap = false; } }
    size_t a = o.find_first_not_of(' '), b = o.find_last_not_of(' ');
    return a == string::npos ? "" : o.substr(a, b - a + 1);
}
static string lua_text(const string& s) { string o = "\""; for (char c : s) { if (c == '\\' || c == '"') o += '\\'; o += c; } return o + "\""; }
static string text_at(const Bytes& d, size_t s) { if (s >= d.size()) bad("a table is cut short"); auto e = std::find(d.begin() + s, d.end(), 0); return string(d.begin() + s, e); }
static u32 hex32(const string& s) { return (u32)strtoul(s.c_str(), nullptr, 16); }

// texts.cs: the descriptions in English, German, Spanish and Portuguese, looked for in data.rpf.
static bool packed_text(const Bytes& d, size_t at, size_t len, size_t most, Bytes& o) { return at + 6 <= len && d[at] == 0x78 && d[at + 1] == 0xDA && inflate(&d[at + 2], len - at - 2, most, o); }
static bool text_table(const Bytes& x, std::map<u32, string>& o)
{
    static const uint8_t mark[] = { 0x89, 0x88, 0x47, 0xA8 };
    size_t q = std::search(x.begin(), x.end(), mark, mark + 4) - x.begin(); if (q + 64 > x.size()) return false;
    int64_t places = U32(&x[q + 8]) & 0xFFFFFFF, count = (int32_t)U32(&x[q + 4]) / 16, keys = U32(&x[q + 40]) & 0xFFFFFFF, size = (int32_t)U32(&x[q + 36]), texts = U32(&x[q + 56]) & 0xFFFFFFF, n = x.size();
    if (size < 0 || count < 0 || keys + size > n || places + 16 * count > n) return false;
    for (int64_t b = keys; b + 272 <= keys + size; b += 272) for (int64_t a = b + 16; a < b + 272; a += 16) {
        u64 v = U64(&x[a + 8]); if (!(v & 1) || (v >> 24) >= (u64)count) continue;
        int64_t s = texts + (int64_t)(U64(&x[places + 16 * (int64_t)(v >> 24) + 8]) >> 20); if (s >= n || s < 0) continue;
        auto e = std::find(x.begin() + s, x.end(), 0); if (e != x.end() && e > x.begin() + s) o[U32(&x[a])] = string(x.begin() + s, e);
    }
    return true;
}
static int save_texts(const fs::path& data, const std::vector<string>& rows, const fs::path& folder)
{
    static const char* const Lang[] = { "en", "de", "es", "pt" }; static const string Start[] = { "Robust commercial van", "Robuster Van", "Furgoneta comercial robusta", "Van comercial robusta" };
    const size_t Step = 32 << 20, More = 1 << 20, Page = 65536;
    File f(data); Bytes d(Step + More), x, y; bool done[4] = {}; int all = 0;
    for (int64_t from = 0; from < f.size && all < 4; from += Step) {
        size_t len = f.some(from, d.data(), d.size());
        for (size_t i = 0; i < Step && i + 1 < len; i += 16) {
            if (d[i] != 0x78 || d[i + 1] != 0xDA || !packed_text(d, i, len, 24, x) || x.size() < 24 || memcmp(&x[16], "0DRP", 4) || !packed_text(d, i, len, Page, x)) continue;
            int lang = -1;
            for (int n = 0; n < 4 && lang < 0; n++) if (!done[n] && std::search(x.begin(), x.end(), Start[n].begin(), Start[n].end()) != x.end()) lang = n;
            if (lang < 0) continue;
            if (x.size() == Page) for (size_t p = i + 16; p < i + (More >> 1) && p < len; p += 16)   // there may be a second block
                if (packed_text(d, p, len, Page, y) && y.size() >= 256) { x.insert(x.end(), y.begin(), y.end()); break; }
            std::map<u32, string> t; if (!text_table(x, t)) continue;
            string o = "--!nonstrict\n-- The game's own descriptions, taken out of this game by install-linux.sh. Not part of the mod: please don't share this file.\nreturn {\n"; int had = 0;
            for (const string& row : rows) {
                auto w = split(row, ' '); if (w.size() != 2) continue;
                auto s = t.find(hex32(w[1])); if (s == t.end()) continue;
                o += "[\"" + w[0] + "\"] = " + lua_text(clean(s->second, false)) + ",\n"; had++;
            }
            if (!had) continue;
            o += "}\n"; write(folder / (string("leonidacollectibles_about_") + Lang[lang] + ".luau"), o.data(), o.size()); done[lang] = true; all++;
        }
    }
    return all;
}

// names.cs: names the running game can't give, for all of its languages but English. names.txt says where they are.
class NameTable {
    Bytes d; std::vector<u32> kind; std::vector<size_t> start; std::unordered_map<u32, u64> keys;
    size_t at(u64 p) const { size_t b = (p & 0xFFFFF) - 1; if (b >= start.size()) bad("a table is damaged"); return start[b] + (p >> 20); }
public:
    explicit NameTable(Bytes data) : d(std::move(data))
    {
        size_t p = 0, size = 0; while (u32at(d, p) != 0xA8478889) p++;
        for (; p + 16 <= d.size(); p += 16) {
            u32 n = U32(&d[p + 4]), place = U32(&d[p + 8]); if (U32(&d[p + 12]) || !n || place >> 28 != 5) break;
            if (kind.size() == 2) size = n;
            kind.push_back(U32(&d[p])); start.push_back(place & 0xFFFFFFF);
        }
        if (start.size() < 3) bad("a table is damaged");
        for (size_t g = start[2]; g + 272 <= start[2] + size; g += 272) for (size_t r = g + 16; r < g + 272; r += 16) { u64 v = u64at(d, r + 8); if (v & 0xFFFFF) keys[u32at(d, r)] = v; }
    }
    string get(u32 label) const
    {
        auto it = keys.find(label); if (it == keys.end()) return "";
        u64 v = it->second; size_t rec = at(v); string s;
        if (kind[(v & 0xFFFFF) - 1] != 0x956A9DF5) s = text_at(d, at(u64at(d, rec + 8)));
        else {
            int count = u32at(d, rec + 8); size_t from = at(u64at(d, rec + 16)); bool got = false;
            for (u32 mark : { 0x10000u, 0u }) for (int i = 0; i < count && !got; i++) {
                size_t f = from + 32 * i; bool basic = u32at(d, f + 8) == mark; for (int k = 12; k < 32; k += 4) basic = basic && u32at(d, f + k) == 0;
                if (basic) { s = text_at(d, at(u64at(d, f))); got = true; }
            }
            if (!got) s = text_at(d, at(u64at(d, from)));
        }
        return clean(s, true);
    }
};
static u32 crc(const Bytes& d) { u32 r = ~0u; for (uint8_t b : d) { r ^= b; for (int k = 0; k < 8; k++) r = r & 1 ? 0xEDB88320 ^ (r >> 1) : r >> 1; } return ~r; }
static std::unique_ptr<NameTable> name_table(const fs::path& game, const std::vector<string>& t)
{
    try {
        File f(find_file(game, t.at(3))); if (f.size != atoll(t.at(4).c_str())) return nullptr;
        Bytes all;
        for (const string& part : split(t.at(6), ',')) {   // distance from the beginning + packed length > unpacked length
            long long far, in, out; if (sscanf(part.c_str(), "%lld+%lld>%lld", &far, &in, &out) != 3 || in < 2) return nullptr;
            Bytes p = f.read(atoll(t.at(5).c_str()) + far, in), o; if (!inflate(&p[2], p.size() - 2, out, o) || (long long)o.size() != out) return nullptr;
            all.insert(all.end(), o.begin(), o.end());
        }
        return crc(all) == hex32(t.at(7)) ? std::make_unique<NameTable>(std::move(all)) : nullptr;
    } catch (const std::runtime_error&) { return nullptr; }
}
static int save_names(const fs::path& game, const std::vector<string>& rows, const std::vector<string>& about, const fs::path& folder, int& lost)
{
    std::map<string, std::vector<string>> tables; std::vector<string> languages; int all = 0;
    for (const string& r : rows) if (r.rfind("T ", 0) == 0) { auto t = split(r, ' '); if (t[1] != "american" && std::find(languages.begin(), languages.end(), t[1]) == languages.end()) languages.push_back(t[1]); tables[t[1] + " " + t[2]] = t; }
    for (const string& lang : languages) {
        std::map<string, std::unique_ptr<NameTable>> open;
        auto get = [&](const string& table, u32 label) -> string {
            auto it = open.find(table);
            if (it == open.end()) { auto row = tables.find(lang + " " + table); it = open.emplace(table, row == tables.end() ? nullptr : name_table(game, row->second)).first; if (!it->second) lost++; }
            return it->second ? it->second->get(label) : "";
        };
        string names, told, first;
        for (const string& r : rows) {
            auto w = split(r, ' '); if (w.size() < 6 || w[0] != "N") continue;   // N table label languages id which
            auto in = split(w[3], ','); if (std::find(in.begin(), in.end(), lang) == in.end()) continue;
            string s = get(w[1], hex32(w[2]));
            if (w[5] == "A") { first = s; continue; }
            if (s.empty() || (w[5] == "B" && first.empty())) continue;
            if (w[5] == "B") s = first + " & " + s;
            names += "[\"" + w[4] + "\"]=" + lua_text(s) + ",\n";
        }
        for (const string& r : about) { auto w = split(r, ' '); if (w.size() != 2) continue; string s = get("8ed87f72", hex32(w[1])); if (!s.empty()) told += "[\"" + w[0] + "\"]=" + lua_text(s) + ",\n"; }
        if (names.empty() && told.empty()) continue;
        string o = "--!nonstrict\n-- The game's own names, taken out of this game by install-linux.sh. Not part of the mod: please don't share this file.\nreturn { names = {\n" + names + "}, about = {\n" + told + "} }\n";
        write(folder / ("leonidacollectibles_game_" + tables.at(lang + " 43bace08").at(8) + ".luau"), o.data(), o.size()); all++;
    }
    return all;
}

#ifndef COMPARE
int main(int argc, char** argv)
{
    if (argc != 4) { fprintf(stderr, "usage: extract <game folder> <installer folder> <output folder>\n"); return 2; }
    fs::path game = argv[1], here = argv[2], out = argv[3];
    try {
        fs::create_directories(out / "lib"); fs::create_directories(out / "leonidacollectibles_game");
        fs::path file = find_file(game, "data/ttdb/ui/ttdb_ui.ttpf"); size_t good = 0; auto rows = lines(here / "pictures.txt");
        try {
            if (file.empty()) bad("data/ttdb/ui/ttdb_ui.ttpf is not in the game's folder");
            Pictures p(file); int told = 0; size_t n = 0;
            for (const string& row : rows) {
                auto w = split(row, ' ');
                try {
                    if (w.size() != 4) bad("a line of pictures.txt is damaged");
                    int wide = atoi(w[1].c_str()), high = atoi(w[2].c_str()); if (wide < 1 || high < 1 || wide > 4096 || high > 4096) bad("a line of pictures.txt is damaged");
                    Bytes j = jpeg(resize(p.load(key_of(w[3])), wide, high, 0x171724), wide, high, 88);
                    write(out / "leonidacollectibles_game" / (w[0] + ".jpg"), j.data(), j.size()); good++;
                } catch (const fs::filesystem_error&) { throw; } catch (const std::runtime_error& e) { if (told++ < 3) printf("  %s is missing: %s\n", w[0].c_str(), e.what()); }
                if (++n % 100 == 0) { printf("  %zu of %zu pictures\n", n, rows.size()); fflush(stdout); }
            }
        } catch (const fs::filesystem_error&) { throw; } catch (const std::runtime_error& e) { printf("  The pictures could not be read: %s\n", e.what()); }
        auto about = lines(here / "texts.txt"); int texts = 0, names = 0, lost = 0;
        try { texts = save_texts(find_file(game, "data.rpf"), about, out / "lib"); } catch (const fs::filesystem_error&) { throw; } catch (const std::runtime_error& e) { printf("  The descriptions of the vehicles could not be read: %s\n", e.what()); }
        try { names = save_names(game, lines(here / "names.txt"), about, out / "lib", lost); } catch (const fs::filesystem_error&) { throw; } catch (const std::runtime_error& e) { printf("  The names in other languages could not be read: %s\n", e.what()); }
        if (lost) printf("  Some names in other languages were not found, so the mod shows its own there. Your game may be another version.\n");
        printf("From your game: %zu of %zu pictures, vehicle descriptions in %d of 4 languages, names in %d other languages.\n", good, rows.size(), texts, names);
        return good || texts || names ? 0 : 1;
    } catch (const std::exception& e) { fprintf(stderr, "%s\n", e.what()); return 3; }
}
#endif
