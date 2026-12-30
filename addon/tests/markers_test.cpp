// Loads the built add-on like VISE does, with a made-up game (image, store of markers, map camera) and the places of the mod.
// Usage: markers_test.exe <add-on> <file with "list x y" lines>
#include <windows.h>
#include <algorithm>
#include <atomic>
#include <cmath>
#include <cstdio>
#include <cstring>
#include <fstream>
#include <map>
#include <random>
#include <set>
#include <sstream>
#include <string>
#include <vector>
#include <vise.hpp>
#include "../src/markers.hpp"
using namespace addon;
static std::map<std::string, vise_event_fn> g_fn; static std::vector<vise_tick_fn> g_ticks; static std::string g_log; static std::map<std::string, std::string> g_got; static vise_target_image_info_v1 g_image{};
static void VISE_CALL log_line(void*, vise_log_level_t, vise_str_view_t s) { g_log += std::string(s.data, s.len) + "\n"; }
static vise_status_t VISE_CALL subscribe(void*, vise_str_view_t n, vise_event_fn f, void*, vise_handle_t* h) { g_fn[std::string(n.data, n.len)] = f; h->id = 1; return VISE_OK; }
static vise_status_t VISE_CALL emit(void*, vise_str_view_t n, vise_str_view_t p, uint32_t) { g_got[std::string(n.data, n.len).substr(21)].assign(p.data, p.len); return VISE_OK; }
static vise_status_t VISE_CALL tick(void*, vise_tick_fn f, void*, vise_handle_t* h) { g_ticks.push_back(f); h->id = 1; return VISE_OK; }
static vise_status_t VISE_CALL capability(void*, vise_str_view_t, int32_t* o) { *o = 1; return VISE_OK; }
static vise_status_t VISE_CALL image(void*, vise_target_image_info_v1* o) { *o = g_image; return VISE_OK; }
static int g_failed; static void check(bool ok, const char* what) { std::printf("%s %s\n", ok ? "PASS" : "FAIL", what); std::fflush(stdout); g_failed += !ok; }
template <class T> static void put(uint8_t* p, uint64_t at, T v) { VirtualAlloc((void*)((uintptr_t)(p + at) & ~0xFFFull), 0x2000, MEM_COMMIT, PAGE_READWRITE); std::memcpy(p + at, &v, sizeof v); }
static uint8_t* room(size_t n) { return (uint8_t*)VirtualAlloc(nullptr, n, MEM_COMMIT | MEM_RESERVE, PAGE_READWRITE); }

static uint8_t *base, *slots, *points, *map, *store, *cam, *shown, *sel; static uint32_t* flags; static std::atomic<bool> g_run{true}, g_game{true};
constexpr uint32_t kStyle = 0x4D535452; constexpr int kFirst = 300;
static uint8_t* rec(int i) { return slots + 0x150 * (kFirst + i); } static uint8_t* point(int i) { return points + 0x50 * i; } static uint32_t id(int i) { return (kFirst + i) << 8 | 5; }
static void marker(int i, pins::Place p, uint32_t style = kStyle) { flags[kFirst + i] = 5u << 24 | 1u << 23; put(rec(i), 0x140, id(i)); put(rec(i), 0x88, style); put<uint8_t>(rec(i), 0x114, 1); put(point(i), 0, (uint64_t)base + game::kPointTable); std::memcpy(point(i) + 0x10, &p, 12); std::memcpy(rec(i) + 0xD0, &p, 12); put(rec(i), 0xB0, (uint64_t)point(i)); }
static pins::Place at(int i) { pins::Place p; std::memcpy(&p, point(i) + 0x10, 12); return p; }
// The game brings its copies up to date by itself.
static DWORD WINAPI the_game(void*) { while (g_run) { if (g_game) for (int i = -5; i < 2995; ++i) if (flags[kFirst + i] >> 24 == 5) std::memcpy(rec(i) + 0xD0, point(i) + 0x10, 12); Sleep(4); } return 0; }
static pins::View g_view; static float g_width;
static void look(float x, float y, float width) { g_width = width; const float s = 3840 / width; float m[16]{}; m[0] = s; m[5] = -s; m[10] = 1; m[12] = 1920 - x * s; m[13] = 1080 + y * s; m[15] = 1; std::memcpy(g_view.m, m, 64); g_view.w = 3840; g_view.h = 2160; std::memcpy(cam + 0x148 + 0x1B8, &x, 4); std::memcpy(cam + 0x148 + 0x1BC, &y, 4); std::memcpy(shown + 0x1A4E0 + 0x200, m, 64); }
static void send(const char* n, const std::string& p = "{}") { if (p.size() > 4600) check(false, "a payload fits an event"); g_fn[std::string("leonida_collectibles:pins_") + n](nullptr, {}, {p.data(), (uint32_t)p.size()}); }
static void ticks(int ms) { for (DWORD e = GetTickCount() + ms; GetTickCount() < e; Sleep(10)) for (auto f : g_ticks) f(nullptr, .016); }
static void open(bool on) { map[0x40D] = on; }
static bool has(const char* s) { return g_log.find(s) != std::string::npos; }

static std::vector<std::vector<pins::Place>> g_lists; static std::vector<int> g_share, g_of; static const markers::Table* g_t; static int g_n;
static void send_places(int set, int most, bool combine) {
    char t[128]; std::snprintf(t, sizeof t, "{\"set\":%d,\"lists\":%d,\"room\":%d,\"combine\":%s}", set, (int)g_lists.size(), most, combine ? "true" : "false"); send("begin", t);
    for (size_t l = 0; l < g_lists.size(); ++l) for (size_t i = 0; i < g_lists[l].size(); i += 150) { std::string d; for (size_t j = i; j < std::min(i + 150, g_lists[l].size()); ++j) { uint32_t v[3]; std::memcpy(v, &g_lists[l][j], 12); std::snprintf(t, sizeof t, "%s%08x%08x%08x", d.empty() ? "" : " ", v[0], v[1], v[2]); d += t; } send("places", "{\"set\":" + std::to_string(set) + ",\"list\":" + std::to_string(l + 1) + ",\"d\":\"" + d + "\"}"); }
    g_got.erase("pins_shares"); send("end", "{\"set\":" + std::to_string(set) + "}"); for (int i = 0; i < 100 && !g_got.count("pins_shares"); ++i) ticks(20);
    const std::string s = g_got["pins_shares"]; g_share.clear(); if (s.empty()) return check(false, "shares arrive"); g_t = (const markers::Table*)std::stoull(s.substr(s.find("table\":\"") + 8)); std::istringstream in(s.substr(s.find("\"d\":\"") + 5)); for (int k; in >> k;) g_share.push_back(k);
}
static bool make(int set) { // as many as each list gets, on its first places
    g_of.clear(); g_n = 0; std::memset(flags, 0x80, 0x4000); for (int i = -5; i < 0; ++i) marker(i, {1.f * i, 2, 3}, 0x1111);
    for (size_t l = 0; l < g_lists.size(); ++l) { std::string d; const auto out = [&] { if (!d.empty()) send("made", "{\"set\":" + std::to_string(set) + ",\"list\":" + std::to_string(l + 1) + ",\"style\":1297306706,\"d\":\"" + d + "\"}"); d.clear(); };
        for (int i = 0; i < g_share[l]; ++i) { marker(g_n, g_lists[l][i]); g_of.push_back((int)l); char t[16]; std::snprintf(t, sizeof t, "%s%x", d.empty() ? "" : " ", id(g_n++)); d += t; if (d.size() > 3500) out(); } out(); }
    g_got.erase("pins_state"); char f[64]; std::snprintf(f, sizeof f, "{\"set\":%d,\"d\":\"%x\"}", set, id(7)); send("go", f); ticks(30); return g_got["pins_state"] == "{\"set\":" + std::to_string(set) + ",\"on\":true}"; }
// What is on the map against what the table says and what should be there.
static bool right(bool combine, int* shown_out = nullptr) {
    for (int i = 0; i < 40 && !(g_t->version % 2 == 0 && g_t->moving); ++i) Sleep(5);
    bool ok = g_t->moving; int left = 0, n = 0; std::vector<std::vector<char>> got(g_lists.size()); std::set<std::pair<int, int>> seen; for (size_t l = 0; l < g_lists.size(); ++l) got[l].resize(g_lists[l].size());
    const auto in = [&](pins::Place p) { float u, v; return g_view.project(p.x, p.y, u, v) && u >= 0 && u <= 1 && v >= 0 && v <= 1; };
    for (int i = 0; i < g_n; ++i) { const auto& e = g_t->entry[i]; const auto p = at(i); const bool here = in(p); n += here; if (e.id != id(i) || e.list != g_of[i]) ok = false; if (std::memcmp(rec(i) + 0xD0, point(i) + 0x10, 12)) ok = false; if (e.place < 0) { ok &= !here; continue; }
        const auto& q = g_lists[e.list][e.place]; ok &= !std::memcmp(&p, &q, 12); if (!here) continue; ok &= seen.insert({e.list, e.place}).second; ok &= combine || e.count == 1;
        for (int j = e.first; j < e.first + e.count; ++j) { const int o = g_t->order[g_t->start[e.list] + j]; got[e.list][o] = 1; ok &= std::hypot(g_lists[e.list][o].x - p.x, g_lists[e.list][o].y - p.y) <= g_width * .0201f; } }
    // A group's marker can be a little outside while one of its places is inside, so up to a few may differ.
    for (size_t l = 0; l < g_lists.size(); ++l) for (size_t j = 0; j < got[l].size(); ++j) left += !got[l][j] && in(g_lists[l][j]);
    if (std::abs(left - (int)g_t->left_out) > 25) { std::printf("  left out %d, told %u\n", left, g_t->left_out); ok = false; } if (shown_out) *shown_out = n; if (!ok) std::printf("  wrong at width %.0f\n", g_width); return ok; }

int main(int, char** v)
{
    { std::ifstream f(v[2]); int k; float x, y; while (f >> k >> x >> y) { if (k >= (int)g_lists.size()) g_lists.resize(k + 1); bool twice = false; for (auto& p : g_lists[k]) twice |= p.x == x && p.y == y; if (!twice) g_lists[k].push_back({x, y, (float)(g_lists[k].size() % 90)}); } }
    base = (uint8_t*)VirtualAlloc(nullptr, 184995840, MEM_RESERVE, PAGE_READWRITE); slots = room(0x150 * 3400); points = room(0x50 * 3100) + 0x50 * 10; map = room(0x1000); flags = (uint32_t*)room(0x4000); store = room(0x1000); cam = room(0x1000); shown = room(0x1C000); sel = room(0x1000);
    uint8_t *hub = room(0x1000), *buckets = room(0x1000), *entry = room(0x1000);
    put(base, game::kMapManager, (uint64_t)map); put(base, game::kStore, (uint64_t)store); for (int i = 0; i < 8; ++i) put(base, game::kCode + i, game::kCodeIs[i]); put(base, game::kPointTable + 0x28, (uint64_t)base + 0x427C50); put(base, game::kPointTable + 0x60, (uint64_t)base + 0x584A5A0);
    put(store, 0, (uint64_t)slots); put(store, 8, 0x150u); put(store, 12, 3300u); put(store, 0x28, (uint64_t)flags); put(store, 0x30, 1u << 23);
    put(base, game::kHub, (uint64_t)hub); put(hub, 0x20, (uint64_t)buckets); put(hub, 0x28, 16u); put(buckets, 0x23 % 16 * 8, (uint64_t)entry); put(entry, 0, 0x23u); put(entry, 8, (uint64_t)cam + 0x2B0);
    put<uint8_t>(cam, 0x148 + 0xB, 1); put<uint8_t>(cam, 0x148 + 0xD, 1); put(cam, 0x148 + 0x78, (uint64_t)shown); put<uint8_t>(shown, 0x1ABF4, 1); put(shown, 0x19A44, 3840.f); put(shown, 0x19A48, 2160.f); for (int m = 0; m < 3; ++m) for (int i = 0; i < 4; ++i) put(shown, 0x1A4E0 + m * 0x40 + i * 20, 1.f);
    put(base, game::kSelected, (uint64_t)sel); look(-3000, 0, 5000);
    g_image.size = sizeof g_image; g_image.coff_timestamp = 0x6AF783D4; g_image.base_address = (uint64_t)base; g_image.image_size = 184995840; g_image.build = {"1.0.2.1", 7};
    vise_host_api_v1 h{}; h.size = sizeof(h); h.abi_major = VISE_ABI_MAJOR; h.abi_minor = VISE_ABI_MINOR; h.ctx = &h; h.log = log_line; h.subscribe_event = subscribe; h.emit_event = emit; h.register_tick = tick; h.query_capability = capability; h.target_image = image;
    const HMODULE m = LoadLibraryA(v[1]); vise_plugin_info_v1 info{}; info.size = sizeof(info); check(m && ((vise_status_t(*)(const vise_host_api_v1*, vise_plugin_info_v1*))GetProcAddress(m, "vise_plugin_init"))(&h, &info) == VISE_OK, "loads");
    const HANDLE thread = CreateThread(nullptr, 0, the_game, nullptr, 0, nullptr);
    g_image.coff_timestamp = 1; send("begin", "{\"set\":1,\"lists\":1,\"room\":9,\"combine\":true}"); ticks(20); check(g_got["pins_state"].find("another build") != std::string::npos, "another build of the game: refuses and says so"); g_image.coff_timestamp = 0x6AF783D4;
    std::mt19937 r(3); int set = 1;
    for (const auto& [most, combine] : {std::pair{2119, true}, {2990, false}, {1430, true}}) {
        std::printf("== room %d, %s\n", most, combine ? "combined" : "single"); send_places(++set, most, combine); int sum = 0; for (int k : g_share) sum += k; check(g_share.size() == g_lists.size() && sum <= most, "shares for all lists"); check(make(set), "goes");
        std::vector<std::string> home; for (int i = -5; i < g_n; ++i) home.emplace_back((char*)point(i), 0x50); const auto same = [&] { int bad = 0; for (int i = -5; i < g_n; ++i) bad += home[i + 5] != std::string((char*)point(i), 0x50); return bad; };
        open(true); ticks(500); check(!same(), "scripts still run: nothing moves"); Sleep(500); int n = 0; check(right(combine, &n), "the first picture"); const auto dest = at(7);
        bool ok = true; for (int i = 0; i < 25; ++i) { look(-9000.f + r() % 12000, -7000.f + r() % 14000, 1500.f * std::pow(1.15f, (float)(r() % 22))); Sleep(200); ok &= right(combine); } check(ok, "25 places on the map, at every zoom: each place shown once, or in a close group, or counted as left out");
        const auto d = at(7); check(!std::memcmp(&dest, &d, 12), "the destination's marker never moved");
        look(-3000, 0, 32000); Sleep(250); put(sel, 0x650, id(100)); Sleep(80); const auto was = at(100); put(sel, 0x650, 0u); for (int i = 0; i < 6; ++i) { look(-6000 + 1500.f * i, 2000, 3000); Sleep(100); } const auto now = at(100); check(!std::memcmp(&was, &now, 12), "the one the cursor was on stays");
        for (int i = 0; i < 60; ++i) { look(-6000 + 60.f * i, 2000, 8000 - 60.f * i); Sleep(16); } Sleep(200); check(right(combine), "moving and zooming without a stop");
        check(same() > 50, "it did move markers"); open(false); Sleep(60); check(!same(), "closing puts every one back"); ticks(100); check(!same(), "and they stay"); check(g_t->moving == 0, "the table says so");
        open(true); Sleep(700); for (auto f : g_ticks) f(nullptr, .016); check(!same(), "a tick before the map says closed puts them back too"); open(false); ticks(60);
        if (set == 4) {
            std::printf("== trouble\n"); send_places(++set, 2119, true); open(true); Sleep(500); check(same() > 50, "the old set goes on while a new one arrives"); open(false); Sleep(60); ticks(30); check(make(set), "the new one goes");
            open(true); Sleep(500); const int k = 200; flags[kFirst + k] = 7u << 24 | 1u << 23; put(rec(k), 0x140, 0x99999u); const std::string other((char*)rec(k), 0x150), its((char*)point(k), 0x50);
            for (int i = 0; i < 12; ++i) { look(-8000 + 1500.f * i, -4000 + 800.f * i, 4000); Sleep(100); } open(false); Sleep(60); ticks(60); check(other == std::string((char*)rec(k), 0x150) && its == std::string((char*)point(k), 0x50), "a marker that is gone, with another one in its place, is never written");
            int off = 0; for (int i = 0; i < g_n; ++i) if (i != k) { const auto p = at(i); int first = i; while (first && g_of[first - 1] == g_of[i]) --first; off += std::memcmp(&p, &g_lists[g_of[i]][i - first], 12) != 0; } check(!off, "all others are back"); std::printf("  state: %s\n", g_got["pins_state"].c_str());
            send_places(++set, 2119, true); check(make(set), "starts again"); for (int i = 0; i < g_n; i += 10) put(rec(i), 0x88, 0x2222u); open(true); Sleep(400); open(false); ticks(60); check(g_got["pins_state"].find("not the script's") != std::string::npos, "too many markers are not ours: stops");
            send("off"); open(true); Sleep(400); open(false); check(!g_t->moving, "off"); send("begin", "{}"); send("begin", "{\"set\":9,\"lists\":1,\"room\":5}"); send("places", "{\"set\":9,\"list\":1,\"d\":\"zz\"}"); send("places", "{\"set\":9,\"list\":7,\"d\":\"\"}"); send("end", "{\"set\":9}"); send("made", "{\"set\":9}"); send("go", "{\"set\":9}"); ticks(60); check(true, "nonsense does not crash");
        }
    }
    bool foreign = true; for (int i = -5; i < 0; ++i) { const auto p = at(i); foreign &= p.x == i && p.y == 2 && p.z == 3; } check(foreign, "markers of others were never touched");
    game::catch_faults(); auto* gone = (uint64_t*)VirtualAlloc(nullptr, 0x1000, MEM_COMMIT, PAGE_READONLY); uint64_t x = 5, y = 0; uint32_t z = 7; put(entry, 8, 0x12345600ull + 0x2B0);
    check(game::leonida_swap8(gone, 0, 1) == 2 && game::leonida_swap4((uint32_t*)gone, 0, 1) == 2 && !game::leonida_swap8(&x, 4, 9) && x == 5 && game::leonida_swap8(&x, 5, 9) == 1 && x == 9 && game::leonida_swap4(&z, 7, 8) == 1 && z == 8 && game::read((uint64_t)&x, y) && y == 9 && !game::read(0x12345678, y) && !game::read((uint64_t)gone + 0xFFC, y) && !game::find_camera((uint64_t)base), "memory that is gone ends the call, not the game");
    g_run = false; WaitForSingleObject(thread, INFINITE); ((void (*)(const vise_host_api_v1*))GetProcAddress(m, "vise_plugin_shutdown"))(&h); check(true, "ends"); std::printf("%s\n%d failed\n", g_log.c_str(), g_failed); return g_failed;
}
