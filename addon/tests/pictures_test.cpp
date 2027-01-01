// The finished pictures the add-on gives to markers: each icon for one place and for several, with its plate, outline and tip.
// usage: pictures_test <leonidacollectibles_icons.luau> [<sheet.ppm>]     the sheet: all of them, for one and for several, and both as found
#include "../src/pictures.hpp"
#include <fstream>
#include <iostream>
#include <regex>
#include <sstream>
using namespace addon::pictures;
int main(int argc, char** argv)
{
    std::stringstream file; file << std::ifstream(argv[1]).rdbuf();
    const std::string text = file.str(); const std::regex line("    (\\w+) = \"([^\"]+)\",\n");
    std::vector<std::vector<std::uint8_t>> all; int bad = 0, icons = 0;
    std::vector<std::uint8_t> plates[2]; // without a drawing
    for (const bool many : {false, true}) { Shape s; s.pin = 0x528CFF; s.many = many; s.d.assign(many ? 1155 : 900, 'A'); plates[many] = paint(s); }
    for (auto it = std::sregex_iterator(text.begin(), text.end(), line); it != std::sregex_iterator(); ++it, ++icons)
        for (const int k : {0, 1, 2, 3}) {
            const std::string name = (*it)[1], d = (*it)[2]; Shape s; s.many = k & 1; s.pin = k < 2 ? 0x528CFF : 0x5A5A60; s.ink = k < 2 ? 0x1E1432 : 0xC8C8CD; s.d = s.many ? d.substr(900) : d.substr(0, 900);
            auto out = paint(s); const auto no = [&](const char* why) { ++bad; std::cout << "FAIL " << name << (s.many ? ", several: " : ", one: ") << why << "\n"; };
            if (out.size() != kSide * kSide * 4) { no("no picture"); out.assign(kSide * kSide * 4, 0); all.push_back(out); continue; }
            int plate = 0, outline = 0, inked = 0, same = 0, want = 0, outside = 0;
            for (std::size_t i = 0; i < out.size(); i += 4) {
                const auto& bare = plates[s.many]; if (out[i + 3] != bare[i + 3]) ++same;
                const bool full = bare[i] == 0x52 && bare[i + 1] == 0x8C && bare[i + 2] == 0xFF && bare[i + 3] == 255;
                const std::uint32_t is = out[i] << 16 | out[i + 1] << 8 | out[i + 2]; plate += out[i + 3] == 255 && is == s.pin; outline += out[i + 3] == 255 && is == 0; inked += is == s.ink; outside += is == s.ink && !full;
            }
            for (const char c : s.d) for (const int b : {4, 2, 0}) want += (kLetters.find(c) >> b & 3) == 3;
            const auto tip = static_cast<std::size_t>((74 * kSide + 40) * 4);
            if (same) no("another outline than the plate's"); if (plate < 1200) no("no plate"); if (outline < 400) no("no outline"); if (inked != want || want < 100) no("the drawing is not all there"); if (outside) no("the drawing is not on the plate"); if (out[tip + 3] != 255) no("no tip");
            all.push_back(out);
        }
    if (argc > 2) {
        const int across = 24, rows = (static_cast<int>(all.size()) + across - 1) / across; std::string p(static_cast<std::size_t>(across * kSide * rows * kSide * 3), '\x90');
        for (std::size_t n = 0; n < all.size(); ++n) for (int at = 0; at < kSide * kSide; ++at) for (int k = 0; k < 3; ++k) {
            auto& to = p[((n / across * kSide + at / kSide) * across * kSide + n % across * kSide + at % kSide) * 3 + k]; const int a = all[n][at * 4 + 3]; to = static_cast<char>((all[n][at * 4 + k] * a + 0x90 * (255 - a)) / 255);
        }
        std::ofstream(argv[2], std::ios::binary) << "P6 " << across * kSide << " " << rows * kSide << " 255\n" << p;
    }
    std::cout << icons << " icons, " << all.size() << " pictures, " << bad << " failed\n"; return bad || icons < 60;
}
