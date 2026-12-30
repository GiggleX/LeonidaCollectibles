// A click-through window over the game. Nothing in the game's own graphics is touched.
// Way 1: DirectComposition, the graphics card does the work, and only the drawn part is given to Windows. Way 2, if that does
// not start: an ordinary layered window as large as the drawn part.
#pragma once
#include <d3d11.h>
#include <dcomp.h>
#include <dxgi1_2.h>

#include "painter.hpp"

namespace addon::layer {

inline constexpr wchar_t kClass[] = L"LeonidaCollectiblesLayer";

// From Windows' own folder, never a file of the same name next to the game.
inline HMODULE system_dll(const wchar_t* name) { return LoadLibraryExW(name, nullptr, LOAD_LIBRARY_SEARCH_SYSTEM32); }

struct Window {
    HWND hwnd = nullptr, owner = nullptr;
    int way = 0; // 0: none
    HRESULT error = S_OK;
    bool shown = false;
    bool waiting = false; // handed a picture to Windows, not yet asked whether it was taken
    RECT place{};
    Area area;
    LONG ox = 0, oy = 0; // where the drawn part is in the game's picture

    HMODULE d2d = nullptr, d3d = nullptr, dcomp = nullptr;
    Ptr<ID2D1Factory1> factory;
    // way 1
    Ptr<ID3D11Device> device;
    Ptr<ID2D1Device> d2d_device;
    Ptr<IDCompositionDesktopDevice> composer;
    Ptr<IDCompositionTarget> target;
    Ptr<IDCompositionVisual2> visual;
    Ptr<IDCompositionSurface> surface;
    // way 2
    Ptr<ID2D1DCRenderTarget> plain;
    HDC memory = nullptr;
    HBITMAP bitmap = nullptr;
    HGDIOBJ before = nullptr;

    bool start()
    {
        d2d = system_dll(L"d2d1.dll");
        const auto make = d2d ? reinterpret_cast<HRESULT(WINAPI*)(D2D1_FACTORY_TYPE, REFIID, const D2D1_FACTORY_OPTIONS*, void**)>(GetProcAddress(d2d, "D2D1CreateFactory")) : nullptr;
        return make && SUCCEEDED(make(D2D1_FACTORY_TYPE_SINGLE_THREADED, __uuidof(ID2D1Factory1), nullptr, factory.any()));
    }

    void close(Painter& painter)
    {
        painter.pictures.window_gone();
        painter.nothing_shown();
        surface.reset(); visual.reset(); target.reset(); composer.reset(); d2d_device.reset(); device.reset(); plain.reset();
        if (memory) {
            SelectObject(memory, before);
            DeleteDC(memory);
        }
        if (bitmap) DeleteObject(bitmap);
        memory = nullptr;
        bitmap = nullptr;
        if (hwnd && IsWindow(hwnd)) DestroyWindow(hwnd);
        hwnd = nullptr;
        way = 0;
        area = {};
        ox = oy = 0;
        shown = waiting = false;
    }

    bool open(int wanted, HWND game, HINSTANCE self, Painter& painter)
    {
        close(painter);
        owner = game;
        // The same kind of window as VISE Menu's: layered and transparent together let the mouse through.
        const DWORD ex = WS_EX_LAYERED | WS_EX_TRANSPARENT | WS_EX_NOACTIVATE | WS_EX_TOOLWINDOW | WS_EX_TOPMOST | (wanted == 1 ? WS_EX_NOREDIRECTIONBITMAP : 0);
        for (const HWND parent : {game, HWND{}})
            if (!hwnd)
                hwnd = CreateWindowExW(ex, kClass, L"Leonida Collectibles", WS_POPUP, 0, 0, 16, 16, parent, nullptr, self, nullptr);
        if (!hwnd) {
            error = HRESULT_FROM_WIN32(GetLastError());
            return false;
        }
        if (wanted == 1) {
            SetLayeredWindowAttributes(hwnd, 0, 255, LWA_ALPHA);
            error = open_composition();
        } else {
            const auto props = D2D1::RenderTargetProperties(D2D1_RENDER_TARGET_TYPE_DEFAULT, D2D1::PixelFormat(DXGI_FORMAT_B8G8R8A8_UNORM, D2D1_ALPHA_MODE_PREMULTIPLIED), 96, 96);
            error = factory->CreateDCRenderTarget(&props, plain.out());
        }
        if (FAILED(error)) {
            close(painter);
            return false;
        }
        way = wanted;
        return true;
    }

    HRESULT open_composition()
    {
        d3d = d3d ? d3d : system_dll(L"d3d11.dll");
        dcomp = dcomp ? dcomp : system_dll(L"dcomp.dll");
        const auto make = d3d ? reinterpret_cast<PFN_D3D11_CREATE_DEVICE>(GetProcAddress(d3d, "D3D11CreateDevice")) : nullptr;
        const auto compose = dcomp ? reinterpret_cast<HRESULT(WINAPI*)(IUnknown*, REFIID, void**)>(GetProcAddress(dcomp, "DCompositionCreateDevice2")) : nullptr;
        if (!make || !compose)
            return E_NOINTERFACE;
        constexpr D3D_FEATURE_LEVEL levels[] = {D3D_FEATURE_LEVEL_11_0, D3D_FEATURE_LEVEL_10_0};
        HRESULT hr = make(nullptr, D3D_DRIVER_TYPE_HARDWARE, nullptr, D3D11_CREATE_DEVICE_BGRA_SUPPORT, levels, 2, D3D11_SDK_VERSION, device.out(), nullptr, nullptr);
        Ptr<IDXGIDevice> dxgi;
        if (SUCCEEDED(hr)) hr = device->QueryInterface(__uuidof(IDXGIDevice), dxgi.any());
        if (SUCCEEDED(hr)) hr = factory->CreateDevice(dxgi.p, d2d_device.out());
        if (SUCCEEDED(hr)) hr = compose(d2d_device.p, __uuidof(IDCompositionDesktopDevice), composer.any());
        if (SUCCEEDED(hr)) hr = composer->CreateTargetForHwnd(hwnd, TRUE, target.out());
        if (SUCCEEDED(hr)) hr = composer->CreateVisual(visual.out());
        if (SUCCEEDED(hr)) hr = target->SetRoot(visual.p);
        return hr;
    }

    HRESULT resize()
    {
        if (way == 1) {
            Ptr<IDCompositionSurface> made;
            HRESULT hr = composer->CreateSurface(area.w, area.h, DXGI_FORMAT_B8G8R8A8_UNORM, DXGI_ALPHA_MODE_PREMULTIPLIED, made.out());
            if (SUCCEEDED(hr)) hr = visual->SetContent(made.p); // seen from the next Commit on, together with what is drawn
            surface = std::move(made);
            return hr;
        }
        if (!memory) memory = CreateCompatibleDC(nullptr);
        BITMAPINFO info{};
        info.bmiHeader = {sizeof(BITMAPINFOHEADER), static_cast<LONG>(area.w), -static_cast<LONG>(area.h), 1, 32, BI_RGB, 0, 0, 0, 0, 0};
        void* bits = nullptr;
        const HBITMAP made = CreateDIBSection(nullptr, &info, DIB_RGB_COLORS, &bits, nullptr, 0);
        if (!memory || !made)
            return E_OUTOFMEMORY;
        const HGDIOBJ old = SelectObject(memory, made);
        if (bitmap) DeleteObject(bitmap);
        else before = old;
        bitmap = made;
        return S_OK;
    }

    bool too_large(const Box& b) { return area.too_large(static_cast<unsigned>(b.r - b.l), static_cast<unsigned>(b.b - b.t)); }

    // game: the game's picture on the screen, in real pixels.
    HRESULT draw(Painter& painter, const RECT& game)
    {
        const Box& b = painter.bounds;
        const LONG l = static_cast<LONG>(std::floor(b.l)), t = static_cast<LONG>(std::floor(b.t));
        const LONG r = static_cast<LONG>(std::ceil(b.r)), d = static_cast<LONG>(std::ceil(b.b));
        HRESULT hr = S_OK;
        // Not the next picture before Windows has taken the last one: otherwise the driver can pile up memory for them,
        // also while nobody sees the window. Asked here and not right after Commit, where it would cost every second
        // picture. Only this thread waits, never the game.
        if (way == 1 && waiting) {
            waiting = false;
            hr = composer->WaitForCommitCompletion();
            if (FAILED(hr))
                return hr;
        }
        if (area.fit(static_cast<unsigned>(r - l), static_cast<unsigned>(d - t)))
            hr = resize();
        if (FAILED(hr))
            return hr;
        const auto w = static_cast<float>(area.w), h = static_cast<float>(area.h);
        if (way == 1) {
            Ptr<ID2D1DeviceContext> dc;
            POINT at{};
            hr = surface->BeginDraw(nullptr, __uuidof(ID2D1DeviceContext), dc.any(), &at);
            if (FAILED(hr))
                return hr;
            const auto x = static_cast<float>(at.x), y = static_cast<float>(at.y);
            dc->SetDpi(96, 96);
            dc->SetTransform(D2D1::Matrix3x2F::Identity());
            // The surface can be a part of a larger picture: stay inside our part.
            dc->PushAxisAlignedClip(D2D1::RectF(x, y, x + w, y + h), D2D1_ANTIALIAS_MODE_ALIASED);
            dc->Clear(D2D1::ColorF(0, 0, 0, 0));
            painter.paint(dc.p, x - static_cast<float>(l), y - static_cast<float>(t));
            dc->SetTransform(D2D1::Matrix3x2F::Identity());
            dc->PopAxisAlignedClip();
            hr = surface->EndDraw();
            if (SUCCEEDED(hr) && (l != ox || t != oy || !shown)) {
                hr = visual->SetOffsetX(static_cast<float>(l));
                if (SUCCEEDED(hr)) hr = visual->SetOffsetY(static_cast<float>(t));
            }
            if (SUCCEEDED(hr)) hr = composer->Commit();
            waiting = SUCCEEDED(hr);
        } else {
            const RECT all{0, 0, static_cast<LONG>(area.w), static_cast<LONG>(area.h)};
            hr = plain->BindDC(memory, &all);
            if (FAILED(hr))
                return hr;
            plain->BeginDraw();
            plain->Clear(D2D1::ColorF(0, 0, 0, 0));
            painter.paint(plain.p, -static_cast<float>(l), -static_cast<float>(t));
            hr = plain->EndDraw();
            if (FAILED(hr))
                return hr;
            POINT to{game.left + l, game.top + t}, from{0, 0};
            SIZE s{all.right, all.bottom};
            BLENDFUNCTION blend{AC_SRC_OVER, 0, 255, AC_SRC_ALPHA};
            hr = UpdateLayeredWindow(hwnd, nullptr, &to, &s, memory, &from, 0, &blend, ULW_ALPHA) ? S_OK : HRESULT_FROM_WIN32(GetLastError());
        }
        ox = l;
        oy = t;
        return hr;
    }

    void show(const RECT& game)
    {
        if (shown && EqualRect(&game, &place))
            return;
        place = game;
        SetWindowPos(hwnd, HWND_TOPMOST, game.left, game.top, game.right - game.left, game.bottom - game.top,
                     SWP_NOACTIVATE | SWP_NOOWNERZORDER | SWP_SHOWWINDOW | (way == 1 ? 0 : SWP_NOMOVE | SWP_NOSIZE));
        shown = true;
    }
    void hide()
    {
        if (shown && hwnd) ShowWindow(hwnd, SW_HIDE);
        shown = false;
    }
};

} // namespace addon::layer
