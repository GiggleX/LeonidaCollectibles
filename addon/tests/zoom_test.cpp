// zoom_test <file with "list x y" lines>: the groups of every zoom, and whether the markers are enough for every picture. A third word: how many times the places.
#include "../src/zoom.hpp"
#include <chrono>
#include <cstdio>
#include <fstream>
#include <random>
#include <set>
#include <string>
using namespace addon;
static int bad;
static void check(bool ok, const char* w) { std::printf("%s %s\n", ok ? "PASS" : "FAIL", w); bad += !ok; }
int main(int argc, char** a)
{
    std::vector<std::vector<pins::Place>> lists;
    std::ifstream f(a[1]); int k; float x, y;
    const float times = argc > 2 ? std::stof(a[2]) : 1; // more places than there are: copies a little beside
    std::mt19937 r(7); std::uniform_real_distribution<float> off(-150, 150);
    while (f >> k >> x >> y) { if (k >= (int)lists.size()) lists.resize(k + 1); for (int c = 0; c < times; ++c) lists[k].push_back({x + (c ? off(r) : 0), y + (c ? off(r) : 0), 0}); }
    zoom::Tree t; int total = 0;
    for (auto& l : lists) { if (l.empty()) continue; for (auto& p : l) { t.places.push_back(p); t.list_of.push_back(t.lists()); } t.kind.push_back(t.lists()); t.found.push_back(0); }
    const int own = t.lists(), n = (int)t.places.size(); for (int i = 0; i < own; ++i) t.wider.push_back(i / 2); // off: each list for itself. The limit joins two at a time
    auto together = t.kind; for (int i = 0; i < own; ++i) if (i % 10 == 1) together[i] = i - 1; // on: some of them
    const auto now = [] { return std::chrono::steady_clock::now(); };
    std::printf("%d places, %d lists\n", n, own);
    // Every choice of the player, with the game's limit, the higher one, and with other mods that leave hardly any.
    struct Pick { const char* name; float least; bool calm; }; const auto alone = t.kind;
    for (const Pick pick : {Pick{"Automatic", .01f, false}, {"Only when needed", 0, false}, {"Tidy", .01f, true}, {"Small", .005f, false}, {"Medium", .02f, false}, {"Large", .035f, false}, {"Very large", .06f, false}})
        for (const bool lists_on : {true, false}) for (const int room : {2270, 3000, 1200, 500, 150}) {
            t.kind = lists_on ? together : alone; t.least = pick.least; t.calm = pick.calm; auto s = now(); t.build_for(room); const double ms = std::chrono::duration<double, std::milli>(now() - s).count();
            int most = 0, missed = 0, wrong = 0, close = 0, before = -1, back = 0; float coarse = 0, far_out = 0;
            bool order = std::set<int>(t.order.begin(), t.order.end()).size() == t.places.size() && t.order.size() == t.places.size();
            for (int l = 0; l < zoom::kLevels; ++l) { int sum = 0; std::vector<char> has(own); const auto& by = l >= t.shares_from ? t.wider : t.kind;
                for (auto& g : t.level[l]) { sum += g.count; bool in = false; for (int i = g.first; i < g.first + g.count; ++i) { in |= t.order[i] == g.place; wrong += by[t.list_of[t.order[i]]] != by[t.list_of[g.place]]; } wrong += !in; wrong += by[g.show] != by[t.list_of[g.place]]; } wrong += sum != n; }
            const auto look = [&](float cx, float cy, float wide, int l) { int have = 0; for (auto& g : t.level[l]) { auto& p = t.places[g.place]; have += std::fabs(p.x - cx) < wide * .52f && std::fabs(p.y - cy) < wide * 9 / 16 * .52f; } most = std::max(most, have); missed += std::max(0, have - room); coarse = std::max(coarse, t.apart[l] / wide); };
            for (int i = 0; i < 1500; ++i) { const float wide = 150 * std::pow(1.18f, (float)(r() % 34)); auto& o = t.places[r() % n]; look(o.x + off(r) / 300 * wide, o.y + off(r) / 300 * wide, wide, t.level_for(1 / wide, -1)); }
            const int last = t.level_for(1 / 30000.f, -1); far_out = t.apart[last] / 30000; int shown = (int)t.level[last].size(), single = 0; for (auto& g : t.level[last]) single += g.count == 1;
            for (float wide = 30000; wide > 300; wide *= .98f) { const int l = t.level_for(1 / wide, before); back += before >= 0 && l > before; before = l; } for (int i = 0; i < 40; ++i) { const int l = t.level_for(1 / (4000 * (i % 2 ? 1.01f : 1.f)), before); close += i > 1 && l != before; before = l; }
            float widest_own = t.shares_from < zoom::kLevels ? *std::max_element(t.widest, t.widest + t.shares_from) : 0;
            std::printf("%-16s lists %-3s room %4d: at most %4d in a picture, whole map %4d icons (%4d single), %.2f %% apart, coarsest %.1f %%, related lists share from %.0f m, %.0f ms\n", pick.name, lists_on ? "on" : "off", room, most, shown, single, far_out * 100, coarse * 100, widest_own, ms);
            if (missed || wrong || !order || back || close) { ++total; std::printf("  missed %d, wrong %d, order %d, back %d, close %d\n", missed, wrong, order, back, close); }
        }
    check(!total, "every choice at every limit: no picture misses a place");
    { zoom::Tree few; for (int i = 0; i < n; ++i) if (t.list_of[i] < 12) few.places.push_back(t.places[i]), few.list_of.push_back(t.list_of[i]); for (int i = 0; i < 12; ++i) few.kind.push_back(i), few.found.push_back(0); few.wider = few.kind; few.least = 0; few.build_for(2270);
      std::printf("%zu places of 12 lists: %zu icons on the whole map\n", few.places.size(), few.level[few.level_for(1 / 30000.f, -1)].size()); check(few.places.size() > 2270 || few.level_for(1 / 30000.f, -1) == 0, "only when needed: as many as fit stay single"); }
    { // Places at the very same position: one marker for those of a kind, and the icon of what is still to find.
      zoom::Tree s; s.places = {{5, 5, 0}, {5, 5, 0}, {5, 5, 0}, {900, 5, 0}}; s.list_of = {0, 1, 2, 0}; s.kind = s.wider = {0, 0, 1}; s.found = {1, 0, 0}; s.build_for(100); bool ok = s.level[0].size() == 3; for (auto& g : s.level[0]) ok &= s.places[g.place].x == 900 ? g.count == 1 : g.show == 1 ? g.count == 2 : g.show == 2 && g.count == 1; check(ok, "places at the same position"); }
    return bad;
}
