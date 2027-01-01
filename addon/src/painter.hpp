// Paints what the script drew with Direct2D, into whatever target the window has.
#pragma once
#include <d2d1_1.h>
#include <dwrite.h>
#include <wincodec.h>

#include <algorithm>
#include <cmath>
#include <deque>
#include <string>
#include <unordered_map>
#include <vector>

#include <vise/core_runtime.h>

#include "orders.hpp"
#include "safe.hpp"

namespace addon::layer {

template <class T> struct Ptr {
    T* p = nullptr;
    Ptr() = default;
    Ptr(Ptr&& o) noexcept : p(o.p) { o.p = nullptr; }
    Ptr& operator=(Ptr&& o) noexcept { std::swap(p, o.p); return *this; }
    ~Ptr() { reset(); }
    void reset() { if (p) { p->Release(); p = nullptr; } }
    T** out() { reset(); return &p; }
    void** any() { return reinterpret_cast<void**>(out()); }
    T* operator->() const { return p; }
    explicit operator bool() const { return p != nullptr; }
};

inline std::wstring wide(std::string_view s)
{
    std::wstring out;
    if (const int n = MultiByteToWideChar(CP_UTF8, 0, s.data(), static_cast<int>(s.size()), nullptr, 0); n > 0) {
        out.resize(static_cast<std::size_t>(n));
        MultiByteToWideChar(CP_UTF8, 0, s.data(), static_cast<int>(s.size()), out.data(), n);
    }
    return out;
}

// Pictures are read on a thread of their own, so that a large one does not hold up the menu or the game.
struct Pictures {
    enum State { asked, read, failed };
    struct Tint { std::uint32_t colour = 0; std::uint64_t used = 0; Ptr<ID2D1Bitmap> made; };
    struct One {
        State state = asked;
        Ptr<IWICBitmap> plain; // until the window has it
        Ptr<ID2D1Bitmap> made;
        std::vector<Tint> tints; // the icons, once for each colour
        std::size_t bytes = 0;
        std::uint64_t used = 0;
        HRESULT why = S_OK;
    };
    struct Done { std::string file; Ptr<IWICBitmap> plain; HRESULT why; };
    static constexpr std::size_t kMost = 96u * 1024u * 1024u;

    static constexpr std::size_t kTinted = 4u * 1024u * 1024u; // icons are smaller than that

    std::vector<std::uint32_t> dots;
    std::wstring scripts; // with a backslash at the end
    std::unordered_map<std::string, One> all; // the drawing thread's
    std::size_t bytes = 0;
    std::uint64_t frame = 0;
    bool news = false; // something can be drawn now that could not before
    std::string trouble; // for the log
    CRITICAL_SECTION lock;
    std::deque<std::string> wanted; // under the lock
    std::vector<Done> done;         // under the lock
    HANDLE wake = nullptr, thread = nullptr;
    bool quit = false; // under the lock

    Pictures() { InitializeCriticalSection(&lock); }
    ~Pictures()
    {
        if (thread) {
            EnterCriticalSection(&lock);
            quit = true;
            LeaveCriticalSection(&lock);
            SetEvent(wake);
            WaitForSingleObject(thread, INFINITE);
            CloseHandle(thread);
        }
        if (wake) CloseHandle(wake);
        DeleteCriticalSection(&lock);
    }
    Pictures(const Pictures&) = delete;
    Pictures& operator=(const Pictures&) = delete;

    inline static std::atomic<CRITICAL_SECTION*> g_held{nullptr}; // the lock while the picture thread has it
    static DWORD run(void* self) { static_cast<Pictures*>(self)->work(); return 0; }
    static void gone()
    {
        if (CRITICAL_SECTION* held = g_held.exchange(nullptr))
            LeaveCriticalSection(held);
    }

    bool start()
    {
        wake = CreateEventW(nullptr, FALSE, FALSE, nullptr);
        thread = wake ? CreateThread(nullptr, 0, safe::thread<safe::pictures, run, gone>, this, 0, nullptr) : nullptr;
        return thread != nullptr;
    }

    void work()
    {
        const bool com = SUCCEEDED(CoInitializeEx(nullptr, COINIT_MULTITHREADED));
        {
            Ptr<IWICImagingFactory> wic;
            const HRESULT ready = CoCreateInstance(CLSID_WICImagingFactory, nullptr, CLSCTX_INPROC_SERVER, __uuidof(IWICImagingFactory), wic.any());
            for (;;) {
                std::string file;
                EnterCriticalSection(&lock);
                g_held = &lock;
                const bool stop = quit;
                if (!wanted.empty()) {
                    file = std::move(wanted.front());
                    wanted.pop_front();
                }
                g_held = nullptr;
                LeaveCriticalSection(&lock);
                if (stop)
                    break;
                if (file.empty()) {
                    WaitForSingleObject(wake, INFINITE);
                    continue;
                }
                Done d{std::move(file), {}, ready};
                if (SUCCEEDED(ready))
                    d.why = load(wic.p, d.file, d.plain);
                EnterCriticalSection(&lock);
                g_held = &lock;
                done.push_back(std::move(d));
                g_held = nullptr;
                LeaveCriticalSection(&lock);
            }
        }
        if (com) CoUninitialize();
    }

    HRESULT load(IWICImagingFactory* wic, const std::string& file, Ptr<IWICBitmap>& out)
    {
        std::wstring path = scripts + wide(file);
        std::replace(path.begin(), path.end(), L'/', L'\\');
        Ptr<IWICBitmapDecoder> dec;
        Ptr<IWICBitmapFrameDecode> first;
        Ptr<IWICFormatConverter> conv;
        UINT w = 0, h = 0;
        HRESULT hr = wic->CreateDecoderFromFilename(path.c_str(), nullptr, GENERIC_READ, WICDecodeMetadataCacheOnDemand, dec.out());
        if (SUCCEEDED(hr)) hr = dec->GetFrame(0, first.out());
        if (SUCCEEDED(hr)) hr = first->GetSize(&w, &h);
        if (SUCCEEDED(hr) && (!w || !h || w > 8192 || h > 8192 || static_cast<std::uint64_t>(w) * h > 4096u * 4096u)) hr = E_OUTOFMEMORY;
        if (SUCCEEDED(hr)) hr = wic->CreateFormatConverter(conv.out());
        if (SUCCEEDED(hr)) hr = conv->Initialize(first.p, GUID_WICPixelFormat32bppPBGRA, WICBitmapDitherTypeNone, nullptr, 0, WICBitmapPaletteTypeCustom);
        if (SUCCEEDED(hr)) hr = wic->CreateBitmapFromSource(conv.p, WICBitmapCacheOnLoad, out.out());
        return hr;
    }

    // Once per look: takes what was read.
    void next_frame()
    {
        ++frame;
        std::vector<Done> came;
        EnterCriticalSection(&lock);
        came.swap(done);
        LeaveCriticalSection(&lock);
        for (auto& d : came) {
            One& o = all[d.file];
            o.why = d.why;
            o.state = SUCCEEDED(d.why) ? read : failed;
            o.used = frame;
            o.plain = std::move(d.plain);
            if (o.state == failed) {
                char text[40];
                wsprintfA(text, " (0x%08lx)", static_cast<unsigned long>(d.why));
                trouble = "a picture can't be read: " + d.file + text;
                continue;
            }
            UINT w = 0, h = 0;
            o.plain->GetSize(&w, &h);
            o.bytes = static_cast<std::size_t>(w) * h * 4;
            bytes += o.bytes;
            news = true;
        }
        while (bytes > kMost) { // the one not seen for the longest time goes, but never one that is on the screen
            auto oldest = all.end();
            for (auto it = all.begin(); it != all.end(); ++it)
                if (it->second.state == read && it->second.used + 120 < frame && (oldest == all.end() || it->second.used < oldest->second.used))
                    oldest = it;
            if (oldest == all.end())
                break;
            bytes -= oldest->second.bytes;
            all.erase(oldest);
        }
    }

    One* find(std::string_view file) // null while it is not there. Asks for it the first time.
    {
        std::string name(file);
        const auto [it, added] = all.try_emplace(name);
        it->second.used = frame;
        if (added) {
            EnterCriticalSection(&lock);
            wanted.push_back(std::move(name));
            LeaveCriticalSection(&lock);
            SetEvent(wake);
        }
        return it->second.state == read ? &it->second : nullptr;
    }

    ID2D1Bitmap* get(ID2D1RenderTarget* t, std::string_view file)
    {
        One* o = find(file);
        if (!o)
            return nullptr;
        if (!o->made) {
            if (!o->plain || FAILED(t->CreateBitmapFromWicBitmap(o->plain.p, nullptr, o->made.out())))
                return nullptr;
            if (o->bytes > kTinted)
                o->plain.reset(); // the graphics card has it now
        }
        return o->made.p;
    }

    // The picture's shape in one colour. Made here once per colour: Direct2D's own FillOpacityMask shows nothing under Wine.
    ID2D1Bitmap* tinted(ID2D1RenderTarget* t, std::string_view file, float r, float g, float b)
    {
        const auto step = [](float v) { return static_cast<std::uint32_t>(std::clamp(v, 0.f, 1.f) * 63.f + 0.5f) * 255u / 63u; };
        const std::uint32_t cr = step(r), cg = step(g), cb = step(b), colour = cr << 16 | cg << 8 | cb;
        ID2D1Bitmap* same = get(t, file);
        One* o = same ? find(file) : nullptr;
        if (!o || !o->plain)
            return same; // too large for an icon: as it is
        for (Tint& have : o->tints)
            if (have.colour == colour) {
                have.used = frame;
                return have.made.p;
            }
        UINT w = 0, h = 0;
        o->plain->GetSize(&w, &h);
        dots.resize(static_cast<std::size_t>(w) * h);
        if (FAILED(o->plain->CopyPixels(nullptr, w * 4, w * h * 4, reinterpret_cast<BYTE*>(dots.data()))))
            return nullptr;
        for (std::uint32_t& d : dots)
            if (const std::uint32_t a = d >> 24; a != 0)
                d = a << 24 | (cr * a / 255) << 16 | (cg * a / 255) << 8 | cb * a / 255;
        Tint made{colour, frame, {}};
        if (FAILED(t->CreateBitmap(D2D1::SizeU(w, h), dots.data(), w * 4, D2D1::BitmapProperties(D2D1::PixelFormat(DXGI_FORMAT_B8G8R8A8_UNORM, D2D1_ALPHA_MODE_PREMULTIPLIED), 96, 96), made.made.out())))
            return nullptr;
        if (o->tints.size() < 32) {
            o->tints.push_back(std::move(made));
            return o->tints.back().made.p;
        }
        auto oldest = std::min_element(o->tints.begin(), o->tints.end(), [](const Tint& x, const Tint& y) { return x.used < y.used; });
        *oldest = std::move(made); // Direct2D keeps the old one until it is painted
        return oldest->made.p;
    }

    // The window goes, and the graphics card's pictures with it: they are read again when they are wanted.
    void window_gone()
    {
        for (auto it = all.begin(); it != all.end();)
            if (it->second.made) {
                bytes -= it->second.bytes;
                it = all.erase(it);
            } else {
                ++it;
            }
    }
};

struct Painter {
    struct Words {
        Ptr<IDWriteTextLayout> layout;
        float w = 0, h = 0;
    };
    struct Piece {
        vise_external_hud_cmd_v1_t c{};
        const Words* words = nullptr;
        std::string_view file; // into text
        float pw = 0, ph = 0;
    };

    Ptr<IDWriteFactory> write;
    float em = 1.0f; // VISE gives the height of a line, DirectWrite wants the size of the letters
    std::unordered_map<std::string, Words> words; // measured and laid out once
    std::string key;
    Pictures pictures;
    std::vector<Piece> pieces;
    std::string text, last_text; // what the pieces point into, and what is on the screen now
    std::vector<vise_external_hud_cmd_v1_t> last;
    Box bounds;

    bool start(HMODULE dwrite)
    {
        const auto make = reinterpret_cast<HRESULT(WINAPI*)(DWRITE_FACTORY_TYPE, REFIID, IUnknown**)>(GetProcAddress(dwrite, "DWriteCreateFactory"));
        if (!make || FAILED(make(DWRITE_FACTORY_TYPE_SHARED, __uuidof(IDWriteFactory), reinterpret_cast<IUnknown**>(write.out()))))
            return false;
        const Words* w = lay("Ag", 100.0f, 0);
        if (!w || w->h <= 0)
            return false;
        em = 100.0f / w->h;
        words.clear();
        return pictures.start();
    }

    const Words* lay(std::string_view t, float size, int weight)
    {
        if (!(size > 0 && size < 4096))
            return nullptr;
        key.assign(reinterpret_cast<const char*>(&size), sizeof(size));
        key += static_cast<char>('0' + (weight & 3));
        key += t;
        if (const auto it = words.find(key); it != words.end())
            return &it->second;
        Ptr<IDWriteTextFormat> format;
        const auto heavy = weight == 2 ? DWRITE_FONT_WEIGHT_BOLD : weight == 1 ? DWRITE_FONT_WEIGHT_SEMI_BOLD : DWRITE_FONT_WEIGHT_NORMAL;
        if (FAILED(write->CreateTextFormat(L"Segoe UI", nullptr, heavy, DWRITE_FONT_STYLE_NORMAL, DWRITE_FONT_STRETCH_NORMAL, std::max(1.0f, size * em), L"en-us", format.out())))
            return nullptr;
        format->SetWordWrapping(DWRITE_WORD_WRAPPING_NO_WRAP);
        const std::wstring w = wide(t);
        Words made;
        DWRITE_TEXT_METRICS m{};
        if (FAILED(write->CreateTextLayout(w.data(), static_cast<UINT32>(w.size()), format.p, 0, 0, made.layout.out())) || FAILED(made.layout->GetMetrics(&m)))
            return nullptr;
        made.w = m.widthIncludingTrailingWhitespace;
        made.h = m.height;
        return &words.emplace(key, std::move(made)).first->second;
    }

    // VISE asks this for the script while it runs the script's drawing.
    void measure(std::string_view t, float size, int weight, float& w, float& h)
    {
        std::string_view file;
        w = h = 0;
        switch (read(t, file)) {
        case Order::none:
            if (const Words* found = lay(t, size, weight)) {
                w = found->w;
                h = found->h;
            }
            break;
        case Order::ask_layer: w = kHere; break;
        case Order::ask_have: w = pictures.find(file) ? kHere : 0; break;
        default: break;
        }
    }

    // Before VISE is asked: nothing points into the texts now.
    void next_frame()
    {
        pieces.clear();
        if (words.size() > 3000)
            words.clear();
        pictures.next_frame();
    }

    // Takes this mod's part out of VISE's list. Returns whether there is something to show.
    bool take(const vise_external_hud_cmd_v1_t* cmds, std::size_t count, const char* pool, std::size_t pool_len, float view_w, float view_h)
    {
        pieces.clear();
        text.clear();
        bounds = {};
        std::size_t total = 0;
        for (std::size_t i = 0; i < count; ++i)
            if (cmds[i].kind == VISE_EXT_HUD_CMD_TEXT) total += cmds[i].text_len;
        text.reserve(total); // the views into it must stay good
        bool ours = false;
        float pw = 0, ph = 0;
        std::vector<Box>& clip = clips_;
        clip.assign(1, Box{0, 0, view_w, view_h});
        for (std::size_t i = 0; i < count; ++i) {
            Piece p;
            p.c = cmds[i];
            Order order = Order::none;
            std::string_view t, file;
            if (p.c.kind == VISE_EXT_HUD_CMD_TEXT) {
                if (p.c.text_offset > pool_len || p.c.text_len > pool_len - p.c.text_offset)
                    continue;
                t = {pool + p.c.text_offset, p.c.text_len};
                order = read(t, file);
            }
            if (order == Order::begin || order == Order::end) {
                ours = order == Order::begin;
                continue;
            }
            if (!ours)
                continue;
            Box b{p.c.x, p.c.y, p.c.x + p.c.w, p.c.y + p.c.h};
            switch (p.c.kind) {
            case VISE_EXT_HUD_CMD_PUSH_CLIP:
                clip.push_back(clip.back().cut(b));
                pieces.push_back(p);
                continue;
            case VISE_EXT_HUD_CMD_POP_CLIP:
                if (clip.size() > 1) {
                    clip.pop_back();
                    pieces.push_back(p);
                }
                continue;
            case VISE_EXT_HUD_CMD_RECT:
            case VISE_EXT_HUD_CMD_RECT_GRADIENT: break;
            case VISE_EXT_HUD_CMD_RECT_OUTLINE: {
                const float e = p.c.param1;
                b = {b.l - e, b.t - e, b.r + e, b.b + e};
                break;
            }
            case VISE_EXT_HUD_CMD_LINE: {
                const float e = p.c.param0;
                b = {std::min(p.c.x, p.c.w) - e, std::min(p.c.y, p.c.h) - e, std::max(p.c.x, p.c.w) + e, std::max(p.c.y, p.c.h) + e};
                break;
            }
            case VISE_EXT_HUD_CMD_TEXT: {
                if (order == Order::size) {
                    pw = p.c.x;
                    ph = p.c.y;
                    continue;
                }
                if (order == Order::image) {
                    if (!(pw > 0 && ph > 0) || p.c.a <= 0.02f) // the script tries a picture with one that nobody can see
                        continue;
                    pictures.find(file); // it is in use, also while nothing is painted again
                    p.pw = pw;
                    p.ph = ph;
                    b = {p.c.x, p.c.y, p.c.x + pw, p.c.y + ph};
                    p.c.w = pw;
                    p.c.h = ph;
                } else if (order != Order::none) {
                    continue;
                } else {
                    const float size = p.c.param0 > 0 ? p.c.param0 : 16.0f * p.c.param1;
                    p.words = lay(t, size, p.c.weight);
                    if (!p.words)
                        continue;
                    if (p.c.flags != VISE_TEXT_ALIGN_LEFT)
                        p.c.x -= p.c.flags == VISE_TEXT_ALIGN_CENTER ? p.words->w / 2 : p.words->w;
                    p.c.x = std::round(p.c.x); // sharp letters
                    p.c.y = std::round(p.c.y);
                    b = {p.c.x - size * 0.3f, p.c.y - 2, p.c.x + p.words->w + size * 0.3f, p.c.y + p.words->h + 2};
                }
                const std::size_t at = text.size();
                text += t;
                p.c.text_offset = static_cast<std::uint32_t>(at);
                if (order == Order::image)
                    p.file = std::string_view(text).substr(at + (t.size() - file.size()), file.size());
                break;
            }
            default: continue;
            }
            b = b.cut(clip.back());
            if (b.empty())
                continue;
            bounds.add(b);
            pieces.push_back(p);
        }
        return !bounds.empty();
    }

    // Whether the screen already shows exactly this.
    bool same() const
    {
        if (pictures.news || last.size() != pieces.size() || last_text != text)
            return false;
        for (std::size_t i = 0; i < pieces.size(); ++i)
            if (memcmp(&pieces[i].c, &last[i], sizeof(last[i])) != 0)
                return false;
        return true;
    }
    void shown()
    {
        last.resize(pieces.size());
        for (std::size_t i = 0; i < pieces.size(); ++i)
            last[i] = pieces[i].c;
        last_text = text;
        pictures.news = false;
    }
    void nothing_shown()
    {
        last.clear();
        last_text = "\x01"; // no script text is this
    }

    void paint(ID2D1RenderTarget* t, float dx, float dy)
    {
        t->SetTextAntialiasMode(D2D1_TEXT_ANTIALIAS_MODE_GRAYSCALE); // the other kind needs a solid background
        t->SetTransform(D2D1::Matrix3x2F::Translation(dx, dy));
        Ptr<ID2D1SolidColorBrush> ink;
        if (FAILED(t->CreateSolidColorBrush(D2D1::ColorF(1, 1, 1, 1), ink.out())))
            return;
        int clips = 0;
        for (const Piece& p : pieces) {
            const auto& c = p.c;
            const auto box = D2D1::RectF(c.x, c.y, c.x + c.w, c.y + c.h);
            const auto colour = D2D1::ColorF(c.r, c.g, c.b, c.a);
            ink->SetColor(colour);
            switch (c.kind) {
            case VISE_EXT_HUD_CMD_RECT: {
                const float r = std::min({c.param0, c.w / 2, c.h / 2});
                if (r > 0) t->FillRoundedRectangle(D2D1::RoundedRect(box, r, r), ink.p);
                else t->FillRectangle(box, ink.p);
                break;
            }
            case VISE_EXT_HUD_CMD_RECT_OUTLINE: {
                const float r = std::min({c.param0, c.w / 2, c.h / 2});
                if (r > 0) t->DrawRoundedRectangle(D2D1::RoundedRect(box, r, r), ink.p, c.param1);
                else t->DrawRectangle(box, ink.p, c.param1);
                break;
            }
            case VISE_EXT_HUD_CMD_RECT_GRADIENT: {
                const D2D1_GRADIENT_STOP stops[2] = {{0, colour}, {1, D2D1::ColorF(c.r1, c.g1, c.b1, c.a1)}};
                Ptr<ID2D1GradientStopCollection> both;
                Ptr<ID2D1LinearGradientBrush> brush;
                const bool down = c.flags == VISE_GRADIENT_VERTICAL;
                const auto line = D2D1::LinearGradientBrushProperties({c.x, c.y}, {down ? c.x : c.x + c.w, down ? c.y + c.h : c.y});
                if (SUCCEEDED(t->CreateGradientStopCollection(stops, 2, both.out())) && SUCCEEDED(t->CreateLinearGradientBrush(line, both.p, brush.out())))
                    t->FillRectangle(box, brush.p);
                break;
            }
            case VISE_EXT_HUD_CMD_LINE:
                t->DrawLine({c.x, c.y}, {c.w, c.h}, ink.p, c.param0);
                break;
            case VISE_EXT_HUD_CMD_TEXT:
                if (p.words) {
                    t->DrawTextLayout({c.x, c.y}, p.words->layout.p, ink.p);
                } else {
                    const bool white = c.r > 0.996f && c.g > 0.996f && c.b > 0.996f;
                    if (ID2D1Bitmap* b = white ? pictures.get(t, p.file) : pictures.tinted(t, p.file, c.r, c.g, c.b))
                        t->DrawBitmap(b, box, c.a, D2D1_BITMAP_INTERPOLATION_MODE_LINEAR);
                }
                break;
            case VISE_EXT_HUD_CMD_PUSH_CLIP:
                t->PushAxisAlignedClip(box, D2D1_ANTIALIAS_MODE_ALIASED);
                ++clips;
                break;
            case VISE_EXT_HUD_CMD_POP_CLIP:
                if (clips > 0) {
                    t->PopAxisAlignedClip();
                    --clips;
                }
                break;
            default: break;
            }
        }
        while (clips-- > 0)
            t->PopAxisAlignedClip();
        t->SetTransform(D2D1::Matrix3x2F::Identity());
    }

private:
    std::vector<Box> clips_;
};

} // namespace addon::layer
