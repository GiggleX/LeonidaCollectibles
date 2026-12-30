// What the add-on remembers about the raised marker limit from one start of the game to the next, and what follows from it after a
// crash. No Windows in here, so it can be tested anywhere.
#pragma once
#include <cstddef>
#include <cstdio>
#include <string_view>

namespace addon::room {

inline constexpr int kUsual = 2350, kRaised = 3100;     // markers in use altogether, the game's own among them
inline constexpr unsigned kMore = 1500;                 // more entries for the game's list. 1,500 is what was tested
inline constexpr unsigned kMany = 2400, kFew = 2350;    // above kMany a crash counts, until there are only kFew
inline constexpr unsigned long long kSettledMs = 10000; // of ticks after the script's greeting: the start went well

enum class Why : int { none = 0, start = 1, crash = 2 }; // why it was switched off

struct Kept {
    bool on = false;      // the player's switch
    bool trying = false;  // a start with the raised list has begun and not got into the game yet
    bool crashed = false; // the game had a serious fault while many markers were in use, and has not gone on since
    Why why = Why::none;
    bool operator==(const Kept&) const = default;
};

inline int write(char* out, std::size_t size, const Kept& k) noexcept
{
    return std::snprintf(out, size, "leonida-marker-limit 1 on=%d trying=%d crashed=%d why=%d\r\n", k.on, k.trying, k.crashed, static_cast<int>(k.why));
}

// A file that isn't exactly as written counts as none: switched off.
inline Kept parse(std::string_view text) noexcept
{
    char copy[128];
    int v[4]{}, end = 0;
    if (text.size() >= sizeof(copy))
        return {};
    text.copy(copy, text.size());
    copy[text.size()] = 0;
    if (std::sscanf(copy, "leonida-marker-limit 1 on=%d trying=%d crashed=%d why=%d%n", v, v + 1, v + 2, v + 3, &end) != 4 || !end)
        return {};
    for (int i = 0; i < 3; ++i)
        if (v[i] != 0 && v[i] != 1)
            return {};
    if (v[3] < 0 || v[3] > 2)
        return {};
    return {v[0] == 1, v[1] == 1, v[2] == 1, static_cast<Why>(v[3])};
}

// At a start, before anything is changed. True: raise it. What the last session left behind switches it off.
inline bool begin(Kept& k) noexcept
{
    if (!k.on)
        return false;
    if (!k.trying && !k.crashed) {
        k.why = Why::none;
        return true;
    }
    k = {false, false, false, k.trying ? Why::start : Why::crash};
    return false;
}

// The player's switch starts everything over.
inline void choose(Kept& k, bool on) noexcept
{
    k.on = on;
    k.why = Why::none;
}

} // namespace addon::room
