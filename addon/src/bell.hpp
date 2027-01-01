// The script can't send anything while the big map is open: its events wait for the next tick. It can read memory, though, so it says a number by
// reading some of these pages. Nobody writes to them. A page that was read is in the process's working set, and Windows says which ones are.
#pragma once
#include <windows.h>
#define PSAPI_VERSION 2
#include <psapi.h>
#include <cstdint>

namespace addon::bell {

constexpr int kBits = 20; // the page after them says that the number is complete
constexpr std::size_t kPage = 4096;
inline std::uint8_t* g_pages = nullptr;

inline bool read_since(int page) noexcept
{
    PSAPI_WORKING_SET_EX_INFORMATION i{};
    i.VirtualAddress = g_pages + kPage * static_cast<std::size_t>(page);
    return K32QueryWorkingSetEx(GetCurrentProcess(), &i, sizeof(i)) && i.VirtualAttributes.Valid;
}
// For pages that are not locked this takes them out of the working set. They can be read all the time.
inline void forget() noexcept
{
    (void)VirtualUnlock(g_pages, kPage * (kBits + 1));
}
// The number, once; -1: none.
inline int heard() noexcept
{
    if (!g_pages || !read_since(kBits))
        return -1;
    int n = 0;
    for (int b = 0; b < kBits; ++b)
        n |= read_since(b) << b;
    forget();
    return n;
}
// Where the pages are. 0: it does not work here.
inline std::uint64_t open() noexcept
{
    if (g_pages)
        return reinterpret_cast<std::uint64_t>(g_pages);
    g_pages = static_cast<std::uint8_t*>(VirtualAlloc(nullptr, kPage * (kBits + 1), MEM_RESERVE | MEM_COMMIT, PAGE_READONLY));
    if (!g_pages)
        return 0;
    const auto touch = [](int page) { (void)*static_cast<const volatile std::uint8_t*>(g_pages + kPage * static_cast<std::size_t>(page)); };
    bool works = heard() == -1;
    for (const int n : {0x55555, 0xAAAAA, 0}) {
        for (int b = 0; b < kBits; ++b)
            if (n >> b & 1)
                touch(b);
        touch(kBits);
        works = works && heard() == n && heard() == -1;
    }
    if (!works) {
        VirtualFree(g_pages, 0, MEM_RELEASE);
        g_pages = nullptr;
    }
    return reinterpret_cast<std::uint64_t>(g_pages);
}

}
