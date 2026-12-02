#pragma once
#include <windows.h>
#include <objidl.h>
#include <gdiplus.h>
#include <shlwapi.h>
#include <array>
#include <memory>
#include "scene.h"

namespace catshift {

class Sheet {
    IStream* stream = nullptr;
public:
    std::unique_ptr<Gdiplus::Bitmap> image;
    Sheet() = default;
    Sheet(const Sheet&) = delete;
    Sheet& operator=(const Sheet&) = delete;
    ~Sheet() { image.reset(); if (stream) stream->Release(); }

    bool load(HINSTANCE module, int id) {
        auto resource = FindResourceW(module, MAKEINTRESOURCEW(id), RT_RCDATA);
        if (!resource) return false;
        auto bytes = static_cast<const BYTE*>(LockResource(LoadResource(module, resource)));
        if (!bytes) return false;
        stream = SHCreateMemStream(bytes, SizeofResource(module, resource));
        if (!stream) return false;
        image.reset(Gdiplus::Bitmap::FromStream(stream));
        return image && image->GetLastStatus() == Gdiplus::Ok;
    }
};

// The source stream must stay alive until GDI+ releases the image. Keep only a few clips decoded.
class Painter {
    struct Entry { int id = 0; unsigned long long used = 0; std::unique_ptr<Sheet> sheet; };
    std::array<Entry, 3> cache{};
    unsigned long long serial = 0;
    HINSTANCE instance;
    HDC dc = nullptr;
    HBITMAP dib = nullptr;
    HGDIOBJ oldBitmap = nullptr;
    BYTE* pixels = nullptr;
    int width = 0, height = 0;

    void freeSurface() {
        if (oldBitmap) SelectObject(dc, oldBitmap);
        if (dib) DeleteObject(dib);
        if (dc) DeleteDC(dc);
        dc = nullptr; dib = nullptr; oldBitmap = nullptr; pixels = nullptr;
        width = height = 0;
    }

    bool resize(int w, int h) {
        if (w == width && h == height && pixels) return true;
        freeSurface();
        if (w <= 0 || h <= 0) return false;
        BITMAPINFO info{};
        info.bmiHeader.biSize = sizeof(BITMAPINFOHEADER);
        info.bmiHeader.biWidth = w;
        info.bmiHeader.biHeight = -h; // Top-down BGRA for UpdateLayeredWindow.
        info.bmiHeader.biPlanes = 1;
        info.bmiHeader.biBitCount = 32;
        info.bmiHeader.biCompression = BI_RGB;
        dc = CreateCompatibleDC(nullptr);
        if (!dc) return false;
        dib = CreateDIBSection(dc, &info, DIB_RGB_COLORS, reinterpret_cast<void**>(&pixels), nullptr, 0);
        if (!dib || !pixels) return false;
        oldBitmap = SelectObject(dc, dib);
        if (!oldBitmap || oldBitmap == HGDI_ERROR) return false;
        width = w; height = h;
        return true;
    }

    Sheet* get(Frame frame) {
        const int id = sheetId(frame.cat, frame.action);
        for (auto& entry : cache) {
            if (entry.id == id) { entry.used = ++serial; return entry.sheet.get(); }
        }
        auto& slot = *std::min_element(cache.begin(), cache.end(),
            [](const Entry& a, const Entry& b) { return a.used < b.used; });
        auto sheet = std::make_unique<Sheet>();
        if (!sheet->load(instance, id)) return nullptr;
        slot = {id, ++serial, std::move(sheet)};
        return slot.sheet.get();
    }

public:
    explicit Painter(HINSTANCE module) : instance(module) {}
    ~Painter() { freeSurface(); }

    bool draw(HWND window, Frame frame) {
        RECT rect{};
        if (!GetWindowRect(window, &rect) || !resize(rect.right-rect.left, rect.bottom-rect.top)) return false;
        Sheet* sheet = get(frame);
        if (!sheet) return false;
        {
            Gdiplus::Bitmap surface(width, height, width*4, PixelFormat32bppPARGB, pixels);
            Gdiplus::Graphics g(&surface);
            g.SetCompositingMode(Gdiplus::CompositingModeSourceCopy);
            g.SetInterpolationMode(Gdiplus::InterpolationModeBilinear);
            g.SetPixelOffsetMode(Gdiplus::PixelOffsetModeHalf);
            g.Clear(Gdiplus::Color(0, 0, 0, 0));
            const int x = (frame.index % sheetColumns)*artWidth, y = (frame.index / sheetColumns)*artHeight;
            if (g.DrawImage(sheet->image.get(), Gdiplus::Rect(0, 0, width, height),
                            x, y, artWidth, artHeight, Gdiplus::UnitPixel) != Gdiplus::Ok) return false;
        }
        SIZE size{width, height};
        POINT dest{rect.left, rect.top}, src{};
        BLENDFUNCTION alpha{AC_SRC_OVER, 0, 255, AC_SRC_ALPHA};
        return UpdateLayeredWindow(window, nullptr, &dest, &size, dc, &src, 0, &alpha, ULW_ALPHA) != FALSE;
    }
};
} // namespace catshift
