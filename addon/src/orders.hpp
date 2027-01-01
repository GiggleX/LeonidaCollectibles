// The parts of the drawing that need no Windows: what the script orders inside VISE's list of drawings, and how often to look.
// PROTOCOL.md has the list of orders.
#pragma once
#include <cstdint>
#include <string>
#include <string_view>

#undef small // a macro of Windows with Visual Studio
namespace addon::layer {

inline constexpr float kHere = 7001.f; // the answer to a question that is asked as a text to measure

enum class Order { none, begin, end, size, image, ask_layer, ask_have, unknown };

// Only a plain path below VISE's scripts folder.
inline bool safe_file(std::string_view f) noexcept
{
    if (f.size() < 5 || f.size() > 200 || f.front() == '/' || f.find("..") != f.npos)
        return false;
    for (const char c : f)
        if (static_cast<unsigned char>(c) < 32 || c == ':' || c == '\\' || c == '|' || c == '*' || c == '?' || c == '"' || c == '<' || c == '>')
            return false;
    const auto ends = [&](std::string_view e) {
        if (f.size() <= e.size())
            return false;
        for (std::size_t i = 0; i < e.size(); ++i)
            if ((f[f.size() - e.size() + i] | 32) != (e[i] | 32))
                return false;
        return true;
    };
    return ends(".png") || ends(".jpg") || ends(".jpeg") || ends(".bmp");
}

// file is set for image and ask_have.
inline Order read(std::string_view t, std::string_view& file) noexcept
{
    constexpr std::string_view head = "@leonida_", image = "image|", have = "have|";
    if (t.substr(0, head.size()) != head)
        return Order::none;
    t.remove_prefix(head.size());
    if (t == "begin") return Order::begin;
    if (t == "end") return Order::end;
    if (t == "size") return Order::size;
    if (t == "layer") return Order::ask_layer;
    const bool picture = t.substr(0, image.size()) == image;
    if (!picture && t.substr(0, have.size()) != have)
        return Order::unknown;
    file = t.substr(picture ? image.size() : have.size());
    return !safe_file(file) ? Order::unknown : picture ? Order::image : Order::ask_have;
}

struct Box {
    float l = 0, t = 0, r = 0, b = 0;
    bool empty() const noexcept { return !(r > l && b > t); }
    Box cut(const Box& o) const noexcept { return {l > o.l ? l : o.l, t > o.t ? t : o.t, r < o.r ? r : o.r, b < o.b ? b : o.b}; }
    void add(const Box& o) noexcept
    {
        if (o.empty())
            return;
        if (empty()) {
            *this = o;
            return;
        }
        if (o.l < l) l = o.l;
        if (o.t < t) t = o.t;
        if (o.r > r) r = o.r;
        if (o.b > b) b = o.b;
    }
};

// The size of the drawn area. It grows at once and shrinks late, so that a changing menu does not make a new one all the time.
struct Area {
    unsigned w = 0, h = 0;
    int small = 0; // so many looks in a row needed less than half
    static unsigned up(unsigned v) noexcept { return (v + 127u) / 128u * 128u; }
    // Once for each look, also when nothing changed.
    bool too_large(unsigned need_w, unsigned need_h) noexcept
    {
        small = static_cast<std::uint64_t>(up(need_w)) * up(need_h) * 2 < static_cast<std::uint64_t>(w) * h ? small + 1 : 0;
        return small >= 90;
    }
    // Returns true when a new one is needed.
    bool fit(unsigned need_w, unsigned need_h) noexcept
    {
        const unsigned nw = up(need_w), nh = up(need_h);
        if (too_large(need_w, need_h)) {
            small = 0;
            w = nw;
            h = nh;
            return true;
        }
        if (nw <= w && nh <= h)
            return false;
        if (nw > w) w = nw;
        if (nh > h) h = nh;
        return true;
    }
};

// About 60 drawings a second, on whole pictures of the screen: so many screen pictures from one drawing to the next.
inline int every(int hz) noexcept
{
    const int n = (hz + 30) / 60;
    return n < 1 ? 1 : n;
}

} // namespace addon::layer
