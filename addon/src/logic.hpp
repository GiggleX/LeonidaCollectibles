// The parts of the add-on that need no Windows, so they can be tested anywhere.
#pragma once
#include <cstddef>
#include <cstdint>
#include <cstdio>
#include <string_view>

namespace addon {

inline constexpr std::string_view kVersion = "1.5.1";
inline constexpr int kProtocol = 1;
inline constexpr std::string_view kGameBuild = "1.0.2.1";
// The script asks for the mouse on every tick. Without a fresh request the mouse goes back to the game, so a script
// that stopped, failed or was removed can never keep it.
inline constexpr std::uint64_t kMouseExpiryMs = 500;
// So long may the mouse move without the launcher reading any of it before its raw input counts as stopped.
inline constexpr std::uint64_t kRawSilentMs = 100;
inline constexpr std::size_t kMostLink = 300;
inline constexpr std::uint64_t kUpdateEveryMs = 30u * 60u * 1000u;

inline bool fresh(std::uint64_t now, std::uint64_t asked) noexcept
{
    return asked != 0 && now >= asked && now - asked < kMouseExpiryMs;
}

inline constexpr std::uint64_t kCheckGapMs = 10u * 1000u; // between two checks the player asks for
inline constexpr std::uint64_t kCheckGiveUpMs = 15u * 1000u; // then the answer is "no", whatever Windows is still waiting for

// How long until the next look for an update. last: when the last one started, 0 for never.
inline std::uint64_t until_next_check(std::uint64_t now, std::uint64_t last) noexcept
{
    if (last == 0 || now < last || now - last >= kUpdateEveryMs)
        return 0;
    return kUpdateEveryMs - (now - last);
}

// A press is kept from the game while the menu has the mouse. A release goes through when the game saw the press.
// Returns true when the event must be kept back; `saw` holds the buttons the game believes are down.
inline bool keep_button(bool wanted, std::uint32_t bit, bool down, std::uint32_t& saw) noexcept
{
    if (down) {
        if (wanted)
            return true;
        saw |= bit;
        return false;
    }
    const bool known = (saw & bit) != 0;
    saw &= ~bit;
    return wanted && !known;
}

// Raw input tells presses and releases of five buttons in ten bits, press first, then the two wheels.
inline std::uint32_t filter_raw_buttons(bool wanted, std::uint32_t flags, std::uint32_t& saw) noexcept
{
    std::uint32_t out = wanted ? flags & ~0xFFFu : flags;
    for (int i = 0; i < 5; ++i) {
        const std::uint32_t press = 1u << (2 * i), release = press << 1, bit = 1u << i;
        if ((flags & press) && !keep_button(wanted, bit, true, saw))
            out |= press;
        if ((flags & release) && !keep_button(wanted, bit, false, saw))
            out |= release;
    }
    return out;
}

// The pointer, 0..1 across the window.
struct Pointer {
    float x = 0.5f, y = 0.5f;
    void move(long dx, long dy, long width, long height) noexcept
    {
        if (width <= 0 || height <= 0)
            return;
        x = clamp(x + static_cast<float>(dx) / static_cast<float>(width));
        y = clamp(y + static_cast<float>(dy) / static_cast<float>(height));
    }
    void set(long at_x, long at_y, long width, long height) noexcept
    {
        x = y = 0.f;
        move(at_x, at_y, width, height);
    }
    static float clamp(float v) noexcept { return v < 0.f ? 0.f : v > 1.f ? 1.f : v; }
};

// Every movement can arrive twice: from the Windows hook, and from the raw input the launcher reads. The launcher's is the
// better one, but it can stop reading at any time (its own cursor is showing, or another mod took the raw input over).
struct Movement {
    bool raw = false; // the launcher is reading
    long held_x = 0, held_y = 0; // from the hook, while it is open whether the launcher reads the same movement
    std::uint64_t held_since = 0;
    // Once per tick, with what came in since the last one. moved: Windows says the mouse moved, whatever the numbers are.
    // dx and dy hold the hook's movement and get the one to use.
    void choose(std::uint64_t now, bool moved, bool raw_came, long raw_x, long raw_y, long& dx, long& dy) noexcept
    {
        if (raw_came) {
            *this = {};
            raw = true;
            dx = raw_x;
            dy = raw_y;
            return;
        }
        if (!raw)
            return;
        if (moved && !held_since)
            held_since = now;
        held_x += dx;
        held_y += dy;
        dx = dy = 0;
        if (held_since && now - held_since >= kRawSilentMs) {
            dx = held_x;
            dy = held_y;
            *this = {};
        }
    }
};

// The payload of leonida_collectibles:pointer. Built from whole numbers, because printf writes 0,5 in some languages.
inline int write_pointer(char* out, std::size_t size, const Pointer& p, std::uint32_t buttons, long wheel, bool moved) noexcept
{
    const int x = static_cast<int>(p.x * 100000.f), y = static_cast<int>(p.y * 100000.f);
    return std::snprintf(out, size, "{\"x\":%d.%05d,\"y\":%d.%05d,\"buttons\":%u,\"wheel\":%ld,\"moved\":%s}", x / 100000,
                         x % 100000, y / 100000, y % 100000, buttons, wheel, moved ? "true" : "false");
}

// The version in GitHub's answer about the latest release: digits and points only, without a leading v.
// Empty when there is none, or when it is not a plain version such as 1.2.0.
inline std::string_view version_in(std::string_view answer) noexcept
{
    constexpr std::string_view key = "\"tag_name\"";
    std::size_t at = answer.find(key);
    if (at == std::string_view::npos)
        return {};
    at += key.size();
    while (at < answer.size() && (answer[at] == ' ' || answer[at] == ':'))
        ++at;
    if (at >= answer.size() || answer[at] != '"')
        return {};
    const std::size_t end = answer.find('"', ++at);
    if (end == std::string_view::npos)
        return {};
    std::string_view tag = answer.substr(at, end - at);
    if (!tag.empty() && (tag[0] == 'v' || tag[0] == 'V'))
        tag.remove_prefix(1);
    if (tag.empty() || tag.size() > 20)
        return {};
    bool digit = false; // the last character was one
    for (const char c : tag) {
        if (c == '.' ? !digit : (c < '0' || c > '9'))
            return {};
        digit = c != '.';
    }
    return digit ? tag : std::string_view{};
}

// What is new in the release, for the message in the game: the hidden comment in its notes (CHANGELOG.md), <!-- news ... -->.
// It stays as GitHub wrote it, a piece of a JSON string with its escapes, so it can go into the payload as it is. Empty when
// there is none, when it is longer than kMostNews, or when anything in it could end the string it is put into.
inline constexpr std::size_t kMostNews = 2000;
inline std::string_view news_in(std::string_view answer) noexcept
{
    constexpr std::string_view key = "\"body\"", start = "<!-- news", end = "-->";
    std::size_t at = answer.find(key);
    if (at == std::string_view::npos || (at = answer.find(start, at)) == std::string_view::npos)
        return {};
    at += start.size();
    const std::size_t stop = answer.find(end, at);
    if (stop == std::string_view::npos || stop - at > kMostNews)
        return {};
    const std::string_view news = answer.substr(at, stop - at);
    for (std::size_t i = 0; i < news.size(); ++i) {
        if (static_cast<unsigned char>(news[i]) < 0x20 || news[i] == '"')
            return {};
        if (news[i] == '\\' && ++i >= news.size())
            return {};
    }
    return news;
}

// The link in the payload of leonida_collectibles:copy_link, {"url":"https://..."}. Returns its length, 0 when it is not a
// plain https address of at most kMostLink characters: letters, digits and the signs an address may have, nothing else.
inline std::size_t link_in(std::string_view payload, char (&out)[kMostLink + 1]) noexcept
{
    constexpr std::string_view key = "\"url\"", start = "https://", signs = "-._~/?#&=+%,:;!*()";
    const auto letter = [](char c) { return (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') || (c >= '0' && c <= '9'); };
    std::size_t at = payload.find(key), n = 0;
    if (at == std::string_view::npos)
        return 0;
    at += key.size();
    while (at < payload.size() && (payload[at] == ' ' || payload[at] == ':'))
        ++at;
    if (at >= payload.size() || payload[at] != '"')
        return 0;
    for (++at; at < payload.size() && payload[at] != '"'; ++at) {
        if (payload[at] == '\\' && (++at >= payload.size() || payload[at] != '/')) // JSON may write / as \/
            return 0;
        if (n >= kMostLink || (!letter(payload[at]) && signs.find(payload[at]) == std::string_view::npos))
            return 0;
        out[n++] = payload[at];
    }
    out[n] = '\0';
    const std::string_view link(out, n);
    if (at >= payload.size() || link.substr(0, start.size()) != start)
        return 0;
    const std::string_view host = link.substr(start.size(), link.find_first_of("/?#", start.size()) - start.size());
    for (const char c : host)
        if (!letter(c) && c != '.' && c != '-')
            return 0;
    const std::size_t point = host.find('.');
    return point != std::string_view::npos && point != 0 && host.back() != '.' ? n : 0;
}

} // namespace addon
