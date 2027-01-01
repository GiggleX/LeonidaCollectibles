// Stands in for VISE's vise_core.dll in markers_test: keeps the last picture the add-on asked for.
#include <vise/game_ui.hpp>
#include <cstdlib>
#include <cstring>
#include <string>
static std::string g_name;
static unsigned char g_rgba[80 * 80 * 4];
static int g_calls;
extern "C" __declspec(dllexport) vise_status_t vise_world_map_variant_v1(const vise_gameui_map_sprite_v1* s, uint32_t* key, const void** record)
{
    static int records[200];
    *key = 0;
    if (++g_calls == 1)
        return VISE_ERR_UNAVAILABLE; // not ready yet: it has to ask again
    if (s->size != sizeof(*s) || s->shape || s->flags || !s->out_revision || s->image_path || s->width != 80 || s->height != s->width)
        return VISE_ERR_INVALID_ARG;
    g_name = s->name;
    std::memcpy(g_rgba, s->rgba, static_cast<size_t>(s->width) * s->height * 4);
    const auto at = [](int x, int y) { return g_rgba + (y * 80 + x) * 4; };
    for (const auto* p : {at(36, 6), at(10, 31), at(70, 31), at(40, 60), at(40, 74)}) // the plate: VISE adds none to these
        if (p[3] != 255)
            return VISE_ERR_INVALID_ARG;
    const bool many = std::memcmp(at(10, 31), at(36, 6), 3) != 0; // only the drawing for several places goes that far
    const int list = std::atoi(g_name.c_str() + g_name.rfind("_l") + 2); // the test counts its lists in the names
    *key = (many ? 0x700000u : 0x600000u) + static_cast<uint32_t>(list);
    *record = &records[list % 200];
    return VISE_OK;
}
extern "C" __declspec(dllexport) const unsigned char* fake_core_last(const char** name) { *name = g_name.c_str(); return g_rgba; }
