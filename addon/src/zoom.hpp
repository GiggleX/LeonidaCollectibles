// Which places of the open map share a marker at which zoom. Only lists of one kind share: cards with cards, all stunts with each other.
// Only numbers: nothing here touches the game.
// The map has levels, each with a distance: at a level no two markers of a kind are closer together than that. At the first, only places at the
// very same position share one.
// A level is made of the groups of the one before it, so zooming in only ever takes groups apart, zooming out only joins them, and moving the map
// changes no group at all. All icons share the markers there are. For each level it is known how wide a picture may be so that they are enough
// wherever it is, so none is ever missing. Where the player's kinds would have to be very far apart for that, the related lists share as well.
#pragma once
#include <algorithm>
#include <cmath>
#include <cstdint>
#include <cstring>
#include <numeric>
#include <unordered_map>
#include <vector>
#include "grouping.hpp"

namespace addon::zoom {

using pins::Place;
using pins::View;

constexpr float kFirst = 1.5f, kStep = 1.18920712f; // metres at the second level, and from one level to the next
constexpr int kLevels = 58;                        // the last one: 24 km
constexpr float kApart = 0.010f;                   // two markers of a kind are never closer on the screen than this part of its width, unless the player picks another: a little less than an icon
constexpr float kAtMost = 0.035f;                  // Tree::calm: further apart far out, up to this
constexpr float kCoarse = 0.035f;                  // further apart than this only because of the limit: from there on the related lists share too
constexpr float kWidest = 60000.f;                 // metres: no picture is wider
constexpr float kClose = 3000.f, kFar = 15000.f;   // metres in the picture: Tree::calm: up to kClose always Tree::least, from kFar on Tree::apart_now
constexpr float kMinimap = 350.f;                  // metres: Tree::calm counts at least the places of a list this close together
constexpr float kAround = 0.10f, kNear = 0.02f;    // around the picture: what is in view as long as there are markers, and at least
constexpr float kTight = 4.f;                      // that many times further apart far out, and those close by begin to give way too

struct Node {
    int place = 0;            // whose position the marker has
    int first = 0, count = 1; // its places: this part of Tree::order
    int show = 0;             // the list whose icon it has: the one with the most places in it
};

struct Tree {
    std::vector<Place> places;       // of all lists, one list after the other
    std::vector<int> list_of;        // for each place
    std::vector<int> kind, found;    // for each list: which lists share markers, and whether it is one of what is found
    std::vector<int> wider;          // the same as kind with all related lists together, whatever the player switched off
    std::vector<int> order;          // the places, so that each group of each level is one part of it
    std::vector<Node> level[kLevels];
    float least = kApart; // the player's choice, 0: only when needed. The markers there are always win
    bool calm = false;    // further apart far out, by how many markers there would be if each icon had some of its own
    float apart_now = kApart;
    float apart[kLevels]{}, widest[kLevels]{}; // of each level: its distance, and the widest picture there are enough markers for
    int shares_from = kLevels; // from this level on the related lists share

    int lists() const { return static_cast<int>(kind.size()); }

    // from: the level from which on the related lists share, kLevels for none.
    void build(int from = kLevels)
    {
        shares_from = from;
        const int n = static_cast<int>(places.size());
        std::vector<std::vector<int>> parts[kLevels]; // for each group: the groups of the level before
        std::vector<Node> now;
        for (int l = 0; l < kLevels; ++l) {
            apart[l] = l == 0 ? 0 : l == 1 ? kFirst : l == from ? apart[l - 1] : apart[l - 1] * kStep;
            level[l].clear();
            if (l == 0) {
                same_place(level[l], parts[l]);
                continue;
            }
            const auto& by = l >= from ? wider : kind;
            const auto kind_of = [&](const Node& g) { return by[static_cast<std::size_t>(list_of[static_cast<std::size_t>(g.place)])]; };
            std::vector<std::vector<int>> of_kind(by.empty() ? 0 : static_cast<std::size_t>(*std::max_element(by.begin(), by.end())) + 1);
            for (std::size_t i = 0; i < level[l - 1].size(); ++i)
                of_kind[static_cast<std::size_t>(kind_of(level[l - 1][i]))].push_back(static_cast<int>(i));
            for (const auto& k : of_kind) {
                now.clear();
                for (const int i : k)
                    now.push_back(level[l - 1][static_cast<std::size_t>(i)]);
                std::vector<std::vector<int>> of;
                now = join(now, apart[l], of);
                for (auto& p : of) {
                    for (int& i : p)
                        i = k[static_cast<std::size_t>(i)];
                    parts[l].push_back(std::move(p));
                }
                level[l].insert(level[l].end(), now.begin(), now.end());
            }
        }
        order.clear();
        order.reserve(static_cast<std::size_t>(n));
        for (std::size_t i = 0; i < level[kLevels - 1].size(); ++i)
            lay(parts, kLevels - 1, static_cast<int>(i));
        for (auto& l : level)
            for (auto& g : l)
                g.show = icon(g);
    }

    // The same for this many markers.
    void build_for(int room)
    {
        build();
        apart_now = least;
        if (calm) {
            int from = 0, fits = 0; // steps of 15 %: the first one that fits
            while (least * std::pow(1.15f, static_cast<float>(fits)) < kAtMost)
                ++fits;
            while (from < fits) {
                const int step = (from + fits) / 2;
                const bool enough = needs(step) <= room;
                (enough ? fits : from) = enough ? step : step + 1;
            }
            apart_now = least * std::pow(1.15f, static_cast<float>(fits));
        }
        const int most = room - std::clamp(room / 10, 1, 40); // some are for the destination and what the cursor is on
        for (int l = 0; l < kLevels; ++l)
            widest[l] = wide_with(level[l], most);
        if (const int from = too_coarse(); from < kLevels && wider != kind) {
            build(from);
            for (int l = from; l < kLevels; ++l)
                widest[l] = wide_with(level[l], most);
        }
    }

    // The group of this level that has this place.
    const Node* group_of(int l, int place) const
    {
        const auto at = static_cast<int>(std::find(order.begin(), order.end(), place) - order.begin());
        for (const auto& g : level[l])
            if (at >= g.first && at < g.first + g.count)
                return &g;
        return nullptr;
    }

    // The level for a zoom. metre: how much of the picture's width one metre takes. before: the one shown now, -1 for none; it stays while
    // the zoom is close to the border between two.
    int level_for(float metre, int before) const
    {
        const float wide = 1 / metre, from = apart_at(wide) * wide;
        const auto takes = [&](float a, float w) { // the first one that is far enough apart and has enough markers
            int l = 0;
            while (l < kLevels - 1 && (apart[l] < a || widest[l] < w))
                ++l;
            return l;
        };
        const int l = takes(from, wide);
        return before > l && before <= takes(from * 1.03f, wide * 1.03f) ? before : l;
    }

    // How close two markers of a kind may be, as a part of the width of a picture this many metres wide, as long as there are markers.
    float apart_at(float wide) const
    {
        if (!calm)
            return least;
        const float t = std::clamp(std::log(wide / kClose) / std::log(kFar / kClose), 0.f, 1.f);
        const float near_by = least * std::max(1.f, apart_now / least / kTight); // hardly any markers: close by too
        return near_by * std::pow(apart_now / near_by, t);
    }
    // The widest picture that shows the level with this distance.
    float wide_for(float apart) const
    {
        float low = 1, high = apart / least;
        for (int i = 0; i < 40; ++i) {
            const float w = std::sqrt(low * high);
            (apart_at(w) * w < apart ? low : high) = w;
        }
        return high;
    }

private:
    void same_place(std::vector<Node>& nodes, std::vector<std::vector<int>>& of) const
    {
        std::unordered_map<std::uint64_t, std::vector<int>> at; // by position: the groups there, one for each kind
        for (int i = 0; i < static_cast<int>(places.size()); ++i) {
            const Place& p = places[static_cast<std::size_t>(i)];
            const auto kind_of = [&](int place) { return kind[static_cast<std::size_t>(list_of[static_cast<std::size_t>(place)])]; };
            std::uint32_t x = 0, y = 0;
            std::memcpy(&x, &p.x, 4);
            std::memcpy(&y, &p.y, 4);
            auto& here = at[static_cast<std::uint64_t>(x) << 32 | y];
            const auto g = std::find_if(here.begin(), here.end(), [&](int o) { return kind_of(nodes[static_cast<std::size_t>(o)].place) == kind_of(i); });
            if (g != here.end()) {
                ++nodes[static_cast<std::size_t>(*g)].count;
                of[static_cast<std::size_t>(*g)].push_back(i);
                continue;
            }
            here.push_back(static_cast<int>(nodes.size()));
            nodes.push_back({i, 0, 1, 0});
            of.push_back({i});
        }
    }
    // How many markers it would take, each icon with its own, when they are this many steps further apart far out.
    int needs(int step)
    {
        apart_now = least * std::pow(1.15f, static_cast<float>(step));
        std::vector<int> share(static_cast<std::size_t>(lists()), 0);
        for (int l = 1; l < kLevels; ++l)
            most_in(level[l], wide_for(apart[l]), share);
        for (int& s : share)
            s += s / 10 + (s > 0); // a picture can lie better than those looked at
        around(share);
        return std::accumulate(share.begin(), share.end(), 0);
    }
    // The widest picture that has at most this many of them in it, wherever it is.
    float wide_with(const std::vector<Node>& nodes, int most) const
    {
        if (static_cast<int>(nodes.size()) <= most)
            return kWidest;
        float low = 0, high = kWidest;
        for (float w = kWidest; w > 100; w *= .8f) // from far out: there the cells below are few
            if (most_at(nodes, w) <= most) {
                low = w;
                break;
            } else
                high = w;
        for (int i = 0; low > 0 && i < 6; ++i) {
            const float w = (low + high) / 2;
            (most_at(nodes, w) <= most ? low : high) = w;
        }
        return low;
    }
    // At least as many as in any picture this wide: it is laid on cells, and counts all it touches.
    int most_at(const std::vector<Node>& nodes, float wide) const
    {
        constexpr int kCells = 64;
        const float size = wide * (1 + 2 * kNear) / kCells;
        const int w = kCells + 1, h = kCells * 9 / 16 + 1;
        float x0 = 1e9f, y0 = 1e9f, x1 = -1e9f, y1 = -1e9f;
        for (const auto& g : nodes) {
            const Place& p = places[static_cast<std::size_t>(g.place)];
            x0 = std::min(x0, p.x), x1 = std::max(x1, p.x), y0 = std::min(y0, p.y), y1 = std::max(y1, p.y);
        }
        const float columns = (x1 - x0) / size + 1, rows = (y1 - y0) / size + 1;
        if (columns * rows > 4e6f) // so close that there are hardly any in it
            return 0;
        const int a = static_cast<int>(columns) + 1, b = static_cast<int>(rows) + 1;
        std::vector<int> sum(static_cast<std::size_t>(a + 1) * static_cast<std::size_t>(b + 1)); // of all cells before
        const auto at = [&](int x, int y) -> int& { return sum[static_cast<std::size_t>(y) * static_cast<std::size_t>(a + 1) + static_cast<std::size_t>(x)]; };
        for (const auto& g : nodes) {
            const Place& p = places[static_cast<std::size_t>(g.place)];
            ++at(static_cast<int>((p.x - x0) / size) + 1, static_cast<int>((p.y - y0) / size) + 1);
        }
        for (int y = 1; y <= b; ++y)
            for (int x = 1; x <= a; ++x)
                at(x, y) += at(x - 1, y) + at(x, y - 1) - at(x - 1, y - 1);
        int most = 0;
        for (int y = 0; y < std::max(1, b - h + 1); ++y)
            for (int x = 0; x < std::max(1, a - w + 1); ++x) {
                const int r = std::min(a, x + w), d = std::min(b, y + h);
                most = std::max(most, at(r, d) - at(x, d) - at(r, y) + at(x, y));
            }
        return most;
    }
    // The first level that is only there because of the limit, and much coarser than the player wants it. kLevels: none.
    int too_coarse() const
    {
        for (int l = 0; l < kLevels - 1; ++l) {
            const float wide = *std::max_element(widest, widest + l + 1);
            if (wide >= kWidest)
                break;
            int next = l + 1;
            while (next < kLevels - 1 && widest[next] <= wide)
                ++next;
            if (apart[next] > std::max(kCoarse, apart_at(wide)) * std::max(wide, 1.f))
                return l + 1;
        }
        return kLevels;
    }
    // For each icon the most in a picture this wide, a little more than what is in it.
    void most_in(const std::vector<Node>& nodes, float wide, std::vector<int>& share) const
    {
        struct At { float x, y; int show; };
        std::vector<At> by;
        for (const auto& g : nodes)
            by.push_back({places[static_cast<std::size_t>(g.place)].x, places[static_cast<std::size_t>(g.place)].y, g.show});
        std::sort(by.begin(), by.end(), [](const At& a, const At& b) { return a.x < b.x; });
        const float w = wide * (.5f + kNear), h = w * 9 / 16;
        std::vector<int> have(share.size());
        std::size_t from = 0;
        for (const auto& o : by) {
            while (by[from].x < o.x - w)
                ++from;
            std::fill(have.begin(), have.end(), 0);
            for (std::size_t i = from; i < by.size() && by[i].x <= o.x + w; ++i)
                have[static_cast<std::size_t>(by[i].show)] += std::fabs(by[i].y - o.y) <= h;
            for (std::size_t i = 0; i < have.size(); ++i)
                share[i] = std::max(share[i], have[i]);
        }
    }
    // At least the most places of a list that are close together: this many markers a list had for the minimap when Tree::calm was tuned.
    void around(std::vector<int>& share) const
    {
        for (std::size_t a = 0; a < places.size();) {
            std::size_t b = a;
            while (b < places.size() && list_of[b] == list_of[a])
                ++b;
            int most = 0;
            for (std::size_t i = a; i < b; ++i) {
                int n = 0;
                for (std::size_t k = a; k < b; ++k)
                    n += (places[i].x - places[k].x) * (places[i].x - places[k].x) + (places[i].y - places[k].y) * (places[i].y - places[k].y) <= kMinimap * kMinimap;
                most = std::max(most, n);
            }
            auto& s = share[static_cast<std::size_t>(list_of[a])];
            s = std::min(std::max(s, most), static_cast<int>(b - a));
            a = b;
        }
    }
    static std::uint64_t cell(float x, float y, float size)
    {
        const auto a = static_cast<std::int32_t>(std::floor(x / size)), b = static_cast<std::int32_t>(std::floor(y / size));
        return static_cast<std::uint64_t>(static_cast<std::uint32_t>(a)) << 32 | static_cast<std::uint32_t>(b);
    }
    std::vector<Node> join(const std::vector<Node>& from, float apart, std::vector<std::vector<int>>& parts) const
    {
        // The biggest ones stay where they are, and the others join the closest of those.
        std::vector<int> by(from.size());
        std::iota(by.begin(), by.end(), 0);
        std::stable_sort(by.begin(), by.end(), [&](int a, int b) { return from[static_cast<std::size_t>(a)].count > from[static_cast<std::size_t>(b)].count; });
        std::unordered_map<std::uint64_t, std::vector<int>> cells;
        std::vector<Node> out;
        const auto closest = [&](const Place& p, float limit) {
            int best = -1;
            float best_d = limit * limit;
            for (int dx = -1; dx <= 1; ++dx)
                for (int dy = -1; dy <= 1; ++dy)
                    if (const auto it = cells.find(cell(p.x + static_cast<float>(dx) * apart, p.y + static_cast<float>(dy) * apart, apart)); it != cells.end())
                        for (const int o : it->second) {
                            const Place& q = places[static_cast<std::size_t>(out[static_cast<std::size_t>(o)].place)];
                            const float d = (q.x - p.x) * (q.x - p.x) + (q.y - p.y) * (q.y - p.y);
                            if (d <= best_d)
                                best = o, best_d = d;
                        }
            return best;
        };
        std::vector<int> rest;
        for (const int i : by) {
            const Node& g = from[static_cast<std::size_t>(i)];
            const Place& p = places[static_cast<std::size_t>(g.place)];
            if (closest(p, apart) >= 0) {
                rest.push_back(i);
                continue;
            }
            cells[cell(p.x, p.y, apart)].push_back(static_cast<int>(out.size()));
            out.push_back({g.place, 0, g.count, 0});
            parts.push_back({i});
        }
        for (const int i : rest) {
            const Node& g = from[static_cast<std::size_t>(i)];
            const auto o = static_cast<std::size_t>(closest(places[static_cast<std::size_t>(g.place)], apart));
            out[o].count += g.count;
            parts[o].push_back(i);
        }
        return out;
    }
    void lay(const std::vector<std::vector<int>>* parts, int l, int i)
    {
        Node& g = level[l][static_cast<std::size_t>(i)];
        g.first = static_cast<int>(order.size());
        for (const int k : parts[l][static_cast<std::size_t>(i)])
            if (l > 0)
                lay(parts, l - 1, k);
            else
                order.push_back(k);
    }
    int icon(const Node& g) const
    {
        std::vector<int> many(kind.size());
        for (int i = g.first; i < g.first + g.count; ++i)
            ++many[static_cast<std::size_t>(list_of[static_cast<std::size_t>(order[static_cast<std::size_t>(i)])])];
        int show = -1;
        for (int l = 0; l < lists(); ++l)
            if (const auto a = static_cast<std::size_t>(l); many[a]) // something is left to find: not the grey one
                if (const auto b = static_cast<std::size_t>(show); show < 0 || found[a] < found[b] || (found[a] == found[b] && many[a] > many[b]))
                    show = l;
        return show;
    }
};

} // namespace addon::zoom
