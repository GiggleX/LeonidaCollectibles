// Which places of a list show as markers of their own on the open map, and which are combined. Only numbers: nothing here
// touches the game, so it is tested without it. Places of different lists are never combined.
#pragma once
#include <algorithm>
#include <cmath>
#include <cstdint>
#include <vector>

namespace addon::pins {

struct Place {
    float x = 0, y = 0, z = 0;
};

// What the open map shows: 4 columns of 4, the plane of the map, and its size in pixels.
struct View {
    float m[16]{}, z = 0, w = 0, h = 0;
    // 0 to 1 across the picture. False: behind the camera.
    bool project(float x, float y, float& u, float& v) const noexcept
    {
        const float d = m[3] * x + m[7] * y + m[11] * z + m[15];
        if (!(d > 0.0001f))
            return false;
        u = (m[0] * x + m[4] * y + m[8] * z + m[12]) / d / w;
        v = (m[1] * x + m[5] * y + m[9] * z + m[13]) / d / h;
        return true;
    }
};

// Combined markers stay close on the screen: never further apart than this part of its width, about the size of an icon.
constexpr float kClosest = 0.02f;
constexpr float kNear = 0.02f, kAround = 0.10f; // how much around the picture counts as in view

struct Group {
    int place;        // where its marker is
    int first, count; // its places: this part of List::order
};

struct List {
    std::vector<Place> places;
    std::vector<int> order; // the places, sorted so that every group is one part of it
    int share = 0;          // how many markers it gets

    // The pairs that join, closest first. The first places.size() nodes are the places themselves.
    struct Node {
        int a = -1, b = -1, place = 0, first = 0, count = 1;
        float wide = 0; // the largest distance between two of its places
    };
    std::vector<Node> nodes;

    void build()
    {
        const int n = static_cast<int>(places.size());
        nodes.clear();
        order.clear();
        if (!n)
            return;
        nodes.reserve(2 * n - 1);
        std::vector<float> apart(static_cast<std::size_t>(n) * n);
        std::vector<int> id(n), next(n); // next: the closest one after it
        std::vector<char> on(n, 1);
        const auto at = [&](int i, int j) -> float& { return apart[static_cast<std::size_t>(i) * n + j]; };
        for (int i = 0; i < n; ++i) {
            Node leaf;
            leaf.place = i;
            leaf.wide = -1; // after two places at the same spot
            nodes.push_back(leaf);
            id[i] = i;
            for (int j = 0; j < n; ++j)
                at(i, j) = std::hypot(places[i].x - places[j].x, places[i].y - places[j].y);
        }
        const auto look = [&](int i) {
            next[i] = -1;
            for (int j = i + 1; j < n; ++j)
                if (on[j] && (next[i] < 0 || at(i, j) < at(i, next[i])))
                    next[i] = j;
        };
        for (int i = 0; i < n; ++i)
            look(i);
        for (int step = 1; step < n; ++step) {
            int a = -1;
            for (int i = 0; i < n; ++i)
                if (on[i] && next[i] >= 0 && (a < 0 || at(i, next[i]) < at(a, next[a])))
                    a = i;
            const int b = next[a];
            const Node &p = nodes[id[a]], &q = nodes[id[b]];
            Node both;
            both.a = id[a];
            both.b = id[b];
            both.wide = at(a, b);
            both.count = p.count + q.count;
            both.place = p.count >= q.count ? p.place : q.place; // the bigger one's marker stays where it is
            id[a] = static_cast<int>(nodes.size());
            nodes.push_back(both);
            on[b] = 0;
            for (int j = 0; j < n; ++j)
                if (on[j] && j != a)
                    at(a, j) = at(j, a) = std::max(at(a, j), at(b, j));
            for (int i = 0; i < n; ++i)
                if (on[i] && (i == a || next[i] == a || next[i] == b))
                    look(i);
        }
        std::vector<int> open{static_cast<int>(nodes.size()) - 1};
        while (!open.empty()) {
            const int i = open.back();
            open.pop_back();
            Node& k = nodes[i];
            if (k.a < 0) {
                k.first = static_cast<int>(order.size());
                order.push_back(k.place);
            } else {
                open.push_back(k.b);
                open.push_back(k.a);
            }
        }
        for (auto& k : nodes) // the parts of a group come before it
            if (k.a >= 0)
                k.first = nodes[k.a].first;
    }

    // How many markers it needs when nothing further apart than this is combined.
    int groups(float distance) const
    {
        int n = nodes.empty() ? 0 : 1;
        for (const auto& k : nodes)
            n += k.a >= 0 && k.wide > distance;
        return n;
    }
    // The most of its places in a picture this wide, wherever it is.
    int most_in(float width) const
    {
        const float a = width / 2 * (1 + kNear), b = a * 9 / 16;
        int most = 0;
        for (const auto& o : places) {
            int n = 0;
            for (const auto& p : places)
                n += std::fabs(p.x - o.x) <= a && std::fabs(p.y - o.y) <= b;
            most = std::max(most, n);
        }
        return most;
    }

    // What to show now. left_out: how many places in the picture are neither shown nor in a group.
    void choose(const View& view, float metre, bool combine, std::vector<Group>& out, int& left_out)
    {
        out.clear();
        const int n = static_cast<int>(places.size());
        if (!n || share <= 0) {
            count_in(view, 0);
            left_out += nodes.empty() ? 0 : inside.back();
            return;
        }
        count_in(view, kAround);
        if (inside.back() > share)
            count_in(view, kNear);
        const float cap = combine ? kClosest / metre : -1; // in metres of the map
        heap.clear();
        const auto less = [this](int i, int j) { return nodes[i].wide < nodes[j].wide; };
        const auto add = [&](int i) { heap.push_back(i); std::push_heap(heap.begin(), heap.end(), less); };
        int count = 0;
        if (inside.back()) {
            add(static_cast<int>(nodes.size()) - 1);
            count = 1;
        }
        // The widest one splits first, as long as there are markers. A small rest is kept for what was split already, or a
        // pair at the border would join and split all the time.
        const int rest = inside.back() <= share ? 0 : std::max(1, share * 3 / 100);
        std::swap(split_before, split_now);
        split_now.assign(nodes.size(), 0);
        split_before.resize(nodes.size(), 0);
        while (!heap.empty()) {
            const int i = heap.front();
            const Node& k = nodes[i];
            if (k.a < 0)
                break; // only single places are left
            const int more = (inside[k.a] > 0) + (inside[k.b] > 0) - 1;
            if (k.wide > cap || count + more <= share - (split_before[i] ? 0 : rest)) {
                std::pop_heap(heap.begin(), heap.end(), less);
                heap.pop_back();
                split_now[i] = 1;
                count += more;
                if (inside[k.a]) add(k.a);
                if (inside[k.b]) add(k.b);
            } else
                break;
        }
        // Too many even so: the ones furthest from the middle are left out.
        if (count > share) {
            const auto from_middle = [&](int i) {
                float u = 9, v = 9;
                const Place& p = places[nodes[i].place];
                return view.project(p.x, p.y, u, v) ? std::hypot(u - .5f, v - .5f) : 99.f;
            };
            ranked.clear();
            for (const int i : heap)
                ranked.push_back({from_middle(i), i});
            std::nth_element(ranked.begin(), ranked.begin() + share, ranked.end());
            for (std::size_t i = static_cast<std::size_t>(share); i < ranked.size(); ++i)
                left_out += inside_picture(view, nodes[ranked[i].second]);
            ranked.resize(static_cast<std::size_t>(share));
            for (const auto& r : ranked)
                out.push_back(group(r.second));
        } else
            for (const int i : heap)
                out.push_back(group(i));
    }

private:
    std::vector<int> inside; // for each node: how many of its places are in view
    std::vector<int> heap;
    std::vector<std::pair<float, int>> ranked;
    std::vector<char> split_before, split_now;

    Group group(int i) const { return {nodes[i].place, nodes[i].first, nodes[i].count}; }
    static bool in(const View& view, const Place& p, float around)
    {
        float u, v;
        return view.project(p.x, p.y, u, v) && u >= -around && u <= 1 + around && v >= -around && v <= 1 + around;
    }
    void count_in(const View& view, float around)
    {
        inside.resize(nodes.size());
        for (std::size_t i = 0; i < nodes.size(); ++i)
            inside[i] = nodes[i].a < 0 ? in(view, places[nodes[i].place], around) : inside[nodes[i].a] + inside[nodes[i].b];
    }
    int inside_picture(const View& view, const Node& k) const
    {
        int n = 0;
        for (int i = k.first; i < k.first + k.count; ++i)
            n += in(view, places[order[i]], 0);
        return n;
    }
};

// Divides the room. Every list gets what a picture several km wide needs, and enough for the whole map when nothing further
// apart than D is combined, with the same D for all.
inline void divide(std::vector<List>& lists, int room, bool combine)
{
    int all = 0;
    for (const auto& l : lists)
        all += static_cast<int>(l.places.size());
    if (all <= room) {
        for (auto& l : lists)
            l.share = static_cast<int>(l.places.size());
        return;
    }
    std::vector<int> least(lists.size()), take(lists.size());
    for (const float width : {8000.f, 7000.f, 6000.f, 5000.f, 4000.f, 3000.f, 2000.f, 1000.f, 0.f}) {
        int sum = 0;
        for (std::size_t i = 0; i < lists.size(); ++i)
            sum += least[i] = width > 0 ? lists[i].most_in(width) : 0;
        if (sum > room)
            continue;
        const auto need = [&](float d, bool keep) {
            int n = 0;
            for (std::size_t i = 0; i < lists.size(); ++i) {
                const int k = std::max(least[i], lists[i].groups(d));
                n += k;
                if (keep) take[i] = k;
            }
            return n;
        };
        float low = 0, high = 40000;
        if (need(high, false) > room)
            continue;
        for (int i = 0; i < 24; ++i) {
            const float middle = (low + high) / 2;
            (need(middle, false) <= room ? high : low) = middle;
        }
        // The closer view comes first: up to 5 km nothing should be missing, whatever that means for the whole map.
        if (combine && high > 500 && width > 5000)
            continue;
        int left = room - need(high, true);
        for (std::size_t i = 0; i < lists.size(); ++i)
            lists[i].share = take[i];
        for (bool any = true; any && left > 0;) { // what is over goes round
            any = false;
            for (auto& l : lists)
                if (left > 0 && l.share < static_cast<int>(l.places.size())) {
                    ++l.share;
                    --left;
                    any = true;
                }
        }
        return;
    }
    int left = room; // hardly any room at all: one each, as far as it goes
    for (auto& l : lists)
        l.share = left > 0 && !l.places.empty() ? (--left, 1) : 0;
}

} // namespace addon::pins
