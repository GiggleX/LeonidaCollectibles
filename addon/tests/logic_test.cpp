// g++ -std=c++20 tests/logic_test.cpp -o /tmp/logic_test && /tmp/logic_test
#undef NDEBUG
#include "../src/logic.hpp"
#include "../src/orders.hpp"
#include <cassert>
#include <cstdio>
#include <string>
using namespace addon;

int main()
{
    // the mouse goes back when the script stops asking
    assert(!fresh(100, 0) && fresh(100, 100) && fresh(599, 100) && !fresh(600, 100) && !fresh(50, 100));
    // the look for updates: at once, then every 30 minutes
    assert(until_next_check(5, 0) == 0);
    assert(until_next_check(1000 + 60000, 1000) == 29 * 60000);
    assert(until_next_check(1000 + 30 * 60000, 1000) == 0 && until_next_check(10, 1000) == 0);
    // buttons
    std::uint32_t saw = 0;
    assert(!keep_button(false, 1, true, saw) && saw == 1 && !keep_button(true, 1, false, saw) && saw == 0);
    assert(keep_button(true, 1, true, saw) && keep_button(true, 1, false, saw) && !keep_button(false, 1, false, saw));
    assert(filter_raw_buttons(false, 0x0001, saw) == 0x0001 && saw == 1);
    assert(filter_raw_buttons(true, 0x0402, saw) == 0x0002 && saw == 0); // the release passes, the wheel does not
    assert(filter_raw_buttons(true, 0x0005, saw) == 0 && filter_raw_buttons(true, 0x000A, saw) == 0);
    assert(filter_raw_buttons(false, 0x0400, saw) == 0x0400);
    // the pointer
    Pointer p;
    p.move(192, -108, 1920, 1080);
    assert(p.x > .599f && p.x < .601f && p.y > .399f && p.y < .401f);
    p.move(-99999, 99999, 1920, 1080);
    // the movement: the launcher's while it reads, the hook's when it stops
    Movement m;
    const auto step = [&m](std::uint64_t now, bool came, long raw, long hook) { long y = 0; m.choose(now, hook != 0, came, raw, 0, hook, y); return hook; };
    assert(step(1000, false, 0, 5) == 5); // never read: the hook at once
    assert(step(1010, true, 7, 5) == 7 && step(1020, true, 7, 0) == 7);
    assert(step(5000, false, 0, 5) == 0 && step(5010, true, 6, 0) == 6); // a tick late is not twice
    assert(step(6000, false, 0, 5) == 0 && step(6050, false, 0, 5) == 0 && step(6100, false, 0, 5) == 15); // stopped: nothing is lost
    assert(step(6110, false, 0, 5) == 5 && step(6120, true, 3, 5) == 3); // and back
    long none = 0; // Windows tells of moves but not how far
    m.choose(6130, true, false, 0, 0, none, none);
    assert(m.raw);
    m.choose(6230, true, false, 0, 0, none, none);
    assert(!m.raw && none == 0);
    char text[160];
    write_pointer(text, sizeof(text), p, 3, -120, true);
    assert(std::string(text) == R"({"x":0.00000,"y":1.00000,"buttons":3,"wheel":-120,"moved":true})");
    assert(write_pointer(text, sizeof(text), p, ~0u, -2147483647L, false) < 160);
    // the version in GitHub's answer
    assert(version_in(R"({"id":1,"tag_name":"v1.0.0","name":"x"})") == "1.0.0");
    assert(version_in(R"({"tag_name": "1.10"})") == "1.10");
    for (const char* bad : {"", "{}", R"({"tag_name":null})", R"({"tag_name":"v"})", R"({"tag_name":"1..2"})", R"({"tag_name":"1.2."})",
                            R"({"tag_name":"1.2-beta"})", R"({"tag_name":"1.2\"})", R"({"tag_name":"1)", R"({"tag_name":"123456789012345678901"})", R"({"tag_name")"})
        assert(version_in(bad).empty());
    // what is new in it
    assert(news_in(R"({"tag_name":"v1.5.1","body":"<!-- news\r\nen: Fixes \"x\".\r\n-->\r\n\r\nText"})") == R"(\r\nen: Fixes \"x\".\r\n)");
    for (const char* bad : {"", R"({"body":"Text"})", R"({"name":"<!-- news a -->"})", R"({"body":"<!-- news a"})", R"({"body":"<!-- news a","x":"-->"})", "{\"body\":\"<!-- news a\nb -->\"}", R"({"body":"<!-- news \-->"})"})
        assert(news_in(bad).empty());
    assert(news_in("{\"body\":\"<!-- news" + std::string(kMostNews, 'x') + "-->\"}").size() == kMostNews && news_in("{\"body\":\"<!-- news" + std::string(kMostNews + 1, 'x') + "-->\"}").empty());
    // the link
    char link[kMostLink + 1];
    assert(link_in(R"({"url":"https://www.reddit.com/r/GTA6/comments/1yjlyh0/a_b/"})", link) == 51 && std::string(link) == "https://www.reddit.com/r/GTA6/comments/1yjlyh0/a_b/");
    assert(link_in(R"({"url": "https:\/\/a.b\/c?d=1&e=%20#f"})", link) && std::string(link) == "https://a.b/c?d=1&e=%20#f");
    assert(link_in("{\"url\":\"https://a.b/" + std::string(kMostLink - 12, 'x') + "\"}", link) == kMostLink);
    assert(!link_in("{\"url\":\"https://a.b/" + std::string(kMostLink - 11, 'x') + "\"}", link));
    for (const char* bad : {"", "{}", R"({"url":1})", R"({"url":""})", R"({"url":"http://a.b"})", R"({"url":"https://"})", R"({"url":"https://a"})", R"({"url":"https://.b"})",
                            R"({"url":"https://a.b@c.d/"})", R"({"url":"https://a.b:8/"})", R"({"url":"https://a.b/ x"})", R"({"url":"https://a.b/\nx"})", R"({"url":"https://a.b/\u0041"})",
                            R"({"url":"https://a.b/é"})", R"({"url":"https://a.b/)", R"({"url":"https://a.b/\)", R"({"url":"calc.exe"})", R"({"url":"https://a.b/$x"})"})
        assert(!link_in(bad, link));
    // the orders inside the drawings
    {
        using namespace addon::layer;
        std::string_view file;
        assert(read("Hello", file) == Order::none && read("@leonida_begin", file) == Order::begin && read("@leonida_end", file) == Order::end);
        assert(read("@leonida_layer", file) == Order::ask_layer && read("@leonida_size", file) == Order::size && read("@leonida_x", file) == Order::unknown);
        assert(read("@leonida_image|lib/a b.PNG", file) == Order::image && file == "lib/a b.PNG");
        assert(read("@leonida_have|a.jpeg", file) == Order::ask_have && file == "a.jpeg");
        for (const char* bad : {"", "a", ".png", "/a.png", "../a.png", "a/../b.png", "c:/a.png", "a\\b.png", "a.exe", "a.png\n", "a.png|"})
            assert(read("@leonida_image|" + std::string(bad), file) == Order::unknown);
        Box b;
        b.add({5, 5, 5, 9});
        assert(b.empty());
        b.add({5, 5, 10, 9});
        b.add({1, 6, 2, 20});
        assert(b.l == 1 && b.t == 5 && b.r == 10 && b.b == 20 && b.cut({20, 0, 30, 30}).empty());
        Area a;
        assert(a.fit(100, 300) && a.w == 128 && a.h == 384 && !a.fit(128, 384) && a.fit(129, 1) && a.w == 256 && a.h == 384);
        for (int i = 0; i < 89; ++i) assert(!a.fit(100, 100));
        assert(a.fit(100, 100) && a.w == 128 && a.h == 128);
        assert(every(24) == 1 && every(60) == 1 && every(75) == 1 && every(120) == 2 && every(144) == 2 && every(165) == 3 && every(240) == 4);
    }
    std::puts("ok");
}
