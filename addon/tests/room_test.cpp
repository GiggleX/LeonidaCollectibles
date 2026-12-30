// What the add-on remembers about the raised marker limit. Usage: g++ -std=c++20 tests/room_test.cpp -o /tmp/r && /tmp/r
#include "../src/room_state.hpp"
#include <string>
using namespace addon::room;
static int g_failed;
static void check(bool ok, const char* what) { std::printf("%s %s\n", ok ? "PASS" : "FAIL", what); g_failed += !ok; }
static Kept again(const Kept& k) { char t[160]; const int n = write(t, sizeof t, k); return parse({t, (size_t)n}); }
int main()
{
    bool all = true;
    for (int i = 0; i < 8; ++i) for (int w = 0; w < 3; ++w) { const Kept k{bool(i & 1), bool(i & 2), bool(i & 4), (Why)w}; all &= again(k) == k; }
    check(all, "everything written is read again");
    bool none = true;
    for (const char* t : {"", "x", "leonida-marker-limit 1 on=1", "leonida-marker-limit 1 on=2 trying=0 crashed=0 why=0", "leonida-marker-limit 2 on=1 trying=0 crashed=0 why=0", "leonida-marker-limit 1 on=1 trying=0 crashed=0 why=7"}) none &= parse(t) == Kept{};
    check(none && parse(std::string(500, 'x')) == Kept{}, "anything else counts as switched off");
    Kept k; check(!begin(k) && k == Kept{}, "switched off: nothing is raised");
    choose(k, true); check(begin(k) && k.on, "switched on: raised at the next start");
    Kept c = k; c.trying = true; check(!begin(c) && !c.on && c.why == Why::start && !c.trying, "a start that got nowhere switches it off"); check(!begin(c) && c.why == Why::start, "and it stays off"); choose(c, true); check(begin(c), "until the player switches it on again");
    c = k; c.crashed = true; check(!begin(c) && !c.on && c.why == Why::crash && !c.crashed, "a crash with many markers switches it off");
    std::printf("%d failed\n", g_failed); return g_failed;
}
