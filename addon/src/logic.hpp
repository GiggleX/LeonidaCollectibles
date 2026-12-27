// The parts of the add-on that need no Windows, so they can be tested anywhere.
#pragma once
#include <cstddef>
#include <cstdint>
#include <cstdio>
#include <string_view>

namespace addon {

inline constexpr std::string_view kVersion = "1.0.0";
inline constexpr int kProtocol = 1;
inline constexpr std::string_view kGameBuild = "1.0.2.1";
// The script asks for the mouse on every tick. Without a fresh request the mouse goes back to the game, so a script
// that stopped, failed or was removed can never keep it.
inline constexpr std::uint64_t kMouseExpiryMs = 500;
inline constexpr std::uint64_t kUpdateEveryMs = 30u * 60u * 1000u;

inline bool fresh(std::uint64_t now, std::uint64_t asked) noexcept
{
    return asked != 0 && now >= asked && now - asked < kMouseExpiryMs;
}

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
    static float clamp(float v) noexcept { return v < 0.f ? 0.f : v > 1.f ? 1.f : v; }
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

} // namespace addon
