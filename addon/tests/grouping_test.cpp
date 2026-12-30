// g++ -std=c++20 -O2 tests/grouping_test.cpp && ./a.out <file with "list x y" lines>
#include "../src/grouping.hpp"
#include <chrono>
#include <cstdio>
#include <fstream>
#include <random>
#include <set>
using namespace addon::pins;
static int bad; static void check(bool ok, const char* w) { std::printf("%s %s\n", ok ? "PASS" : "FAIL", w); bad += !ok; }
static View flat(float x, float y, float width) { View v; v.w = 3840; v.h = 2160; const float s = 3840 / width; v.m[0] = s; v.m[5] = -s; v.m[12] = 1920 - x * s; v.m[13] = 1080 + y * s; v.m[15] = 1; return v; }
int main(int, char** a)
{
    std::vector<List> all; std::ifstream f(a[1]); int k; float x, y; while (f >> k >> x >> y) { if (k >= (int)all.size()) all.resize(k + 1); all[k].places.push_back({x, y, 0}); }
    using C = std::chrono::steady_clock; const auto ms = [](C::time_point t) { return std::chrono::duration<double, std::milli>(C::now() - t).count(); };
    auto t = C::now(); for (auto& l : all) l.build(); std::printf("groups of all lists: %.0f ms\n", ms(t));
    bool perm = true, parts = true, wide = true; for (auto& l : all) { std::set<int> s(l.order.begin(), l.order.end()); perm &= s.size() == l.places.size(); for (auto& n : l.nodes) { bool has = false; float w = 0; if (n.count < 60) for (int i = n.first; i < n.first + n.count; ++i) { has |= l.order[i] == n.place; for (int j = i; j < n.first + n.count; ++j) w = std::max(w, std::hypot(l.places[l.order[i]].x - l.places[l.order[j]].x, l.places[l.order[i]].y - l.places[l.order[j]].y)); } if (n.count < 60) { parts &= has; wide &= std::fabs(w - std::max(0.f, n.wide)) < .5f; } } }
    check(perm && parts, "every place is in the order once, and every group holds its marker's place"); check(wide, "a group is as wide as its furthest two places");
    for (const int room : {2119, 1430, 5000}) for (const bool combine : {true, false}) {
        t = C::now(); divide(all, room, combine); int sum = 0; bool fits = true; for (auto& l : all) sum += l.share, fits &= l.share <= (int)l.places.size(); std::printf("room %d, %s: %.0f ms\n", room, combine ? "combined" : "single", ms(t)); check(sum <= room && fits, "the shares fit the room");
        std::mt19937 r(5); double most = 0; std::vector<Group> out;
        for (float width : {2000.f, 5000.f, 8000.f, 12000.f, 16000.f, 32000.f}) {
            int worst = 0, seen = 0, shown = 0; bool ok = true; float widest = 0;
            for (int i = 0; i < 60; ++i) {
                const float cx = -9000 + (int)(r() % 12000), cy = -7000 + (int)(r() % 14000); const View v = flat(cx, cy, width); int left = 0, n = 0, m = 0; t = C::now();
                for (auto& l : all) { int lost = 0; l.choose(v, 1 / width, combine, out, lost); left += lost; ok &= (int)out.size() <= l.share; m += out.size(); std::vector<char> got(l.places.size());
                    for (auto& g : out) { ok &= combine || g.count == 1; for (int j = g.first; j < g.first + g.count; ++j) { ok &= !got[l.order[j]]; got[l.order[j]] = 1; for (int q = g.first; q < j; ++q) widest = std::max(widest, std::hypot(l.places[l.order[j]].x - l.places[l.order[q]].x, l.places[l.order[j]].y - l.places[l.order[q]].y)); } }
                    int missing = 0; for (size_t j = 0; j < l.places.size(); ++j) { float u = 9, w = 9; v.project(l.places[j].x, l.places[j].y, u, w); const bool in = u >= 0 && u <= 1 && w >= 0 && w <= 1; n += in; missing += in && !got[j]; } ok &= missing == lost; if (missing != lost) std::printf("  missing %d told %d\n", missing, lost); }
                most = std::max(most, ms(t)); worst = std::max(worst, left); if (n > seen) seen = n, shown = m;
            }
            std::printf("  %5.0f m: up to %4d places, %4d markers, widest %.0f m = %.1f %% of the screen, left out at most %d%s\n", width, seen, shown, widest, widest / width * 100, worst, ok && widest / width <= kClosest + .001f ? "" : "  FAIL"), bad += !(ok && widest / width <= kClosest + .001f);
        }
        std::printf("  a look with the checks of this test: at most %.1f ms\n", most);
    }
    // no flicker: the same view again, and tiny steps back and forth, give the same groups
    divide(all, 2119, true); std::vector<Group> o; const auto now = [&](float dx) { std::set<std::pair<int, int>> s; int k = 0; for (auto& l : all) { int z = 0; l.choose(flat(-3000 + dx, 0, 13000), 1 / 13000.f, true, o, z); for (auto& g : o) s.insert({k * 10000 + g.place, g.count}); ++k; } return s; };
    now(0); const auto first = now(0); check(first == now(0), "the same view gives the same groups"); int changes = 0; auto before = first; for (int i = 0; i < 40; ++i) { auto s = now(i % 2 * 15.f); int d = 0; for (auto& g : s) d += !before.count(g); changes += i > 1 ? d : 0; before = s; } std::printf("trembling by 15 m, 38 times: %d changes\n", changes); check(changes < 38 * 6, "hardly anything changes when the hand trembles");
    List one; one.build(); int z = 0; one.choose(flat(0, 0, 100), .01f, true, o, z); check(o.empty() && z == 0, "an empty list"); List same; same.places.assign(5, {1, 1, 0}); same.build(); same.share = 1; same.choose(flat(0, 0, 100), .01f, true, o, z); check(o.size() == 1 && o[0].count == 5, "five places at one spot");
    std::printf("%d failed\n", bad); return bad;
}
