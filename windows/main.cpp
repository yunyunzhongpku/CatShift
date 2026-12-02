#define WIN32_LEAN_AND_MEAN
#define NOMINMAX
#include <windows.h>
#include <windowsx.h>
#include <shellapi.h>
#include <mmsystem.h>
#include <shellscalingapi.h>
#include <cstdlib>
#include <cwchar>
#include "painter.h"

namespace {
using namespace catshift;
constexpr wchar_t className[] = L"CatShift.DesktopPet";
constexpr wchar_t settingsKey[] = L"Software\\CatShift";
constexpr UINT trayEvent = WM_APP + 1;
constexpr UINT_PTR tickTimer = 1, trayRetry = 2;
constexpr Time shiftInterval = 15 * 60 * 1000;
enum Command { Feed = 1, Shift, ShowHide, Corner, Pass, Auto, Sounds, Follow, Quit,
               Rotate, Friendly, Feisty, Nuzzle };

DWORD readSetting(const wchar_t* name) {
    DWORD value = 0, size = sizeof(value);
    if (RegGetValueW(HKEY_CURRENT_USER, settingsKey, name, RRF_RT_REG_DWORD, nullptr, &value, &size)
            != ERROR_SUCCESS) return 0;
    return value;
}

void saveSetting(const wchar_t* name, DWORD value) {
    RegSetKeyValueW(HKEY_CURRENT_USER, settingsKey, name, REG_DWORD, &value, sizeof(value));
}

class PetWindow {
    HINSTANCE module;
    HWND window = nullptr;
    NOTIFYICONDATAW tray{};
    UINT taskbarCreated = 0;
    bool hasTray = false, trayV4 = false, visible = false, pass = false, following = false, registered = false;
    bool sound = false, automatic = false, pressed = false, dragged = false;
    Style style = Style::rotation;
    Scene scene;
    Painter painter;
    Frame lastFrame{-1, Action::idle, -1};
    POINT mouseStart{}, origin{}, hit{};
    Time nextShift = 0, practiceStart = 0;
    int practiceBeat = -1;
    const Time launch = GetTickCount64();

    Time now() const { return GetTickCount64() - launch; }
    void error(const wchar_t* text) const { MessageBoxW(window, text, L"猫交班 · CatShift", MB_OK | MB_ICONWARNING); }

    bool registerKeyboard(bool enable) {
        if (registered == enable) return true;
        RAWINPUTDEVICE device{1, 6, enable ? DWORD(RIDEV_INPUTSINK) : DWORD(RIDEV_REMOVE),
                              enable ? window : nullptr};
        if (!RegisterRawInputDevices(&device, 1, sizeof(device))) return false;
        registered = enable;
        return true;
    }

    void rawInput(HRAWINPUT handle) {
        if (!following || !registered || !visible) return;
        RAWINPUT input{};
        UINT size = sizeof(input);
        if (GetRawInputData(handle, RID_INPUT, &input, &size, sizeof(RAWINPUTHEADER)) != UINT(-1)
                && input.header.dwType == RIM_TYPEKEYBOARD && !(input.data.keyboard.Flags & RI_KEY_BREAK)) {
            // Only the make/break flag is used. Never translate, persist or forward a key.
            scene.type(now());
        }
    }

    void enableTray() {
        hasTray = Shell_NotifyIconW(NIM_ADD, &tray) != FALSE;
        if (hasTray) {
            tray.uVersion = NOTIFYICON_VERSION_4;
            trayV4 = Shell_NotifyIconW(NIM_SETVERSION, &tray) != FALSE;
            KillTimer(window, trayRetry);
        } else {
            SetTimer(window, trayRetry, 3000, nullptr);
            if (pass) setPass(false);
            if (!visible) show(true);
        }
    }

    void setPass(bool value) {
        auto ex = GetWindowLongPtrW(window, GWL_EXSTYLE);
        SetWindowLongPtrW(window, GWL_EXSTYLE, value ? ex | WS_EX_TRANSPARENT : ex & ~LONG_PTR(WS_EX_TRANSPARENT));
        pass = value;
    }

    void show(bool value) {
        if (visible == value) return;
        visible = value;
        pressed = false;
        if (GetCapture() == window) ReleaseCapture();
        practiceBeat = -1;
        scene.silence();
        if (value) {
            nextShift = now() + shiftInterval;
            if (following && !registerKeyboard(true))
                error(L"Windows 未能开启打字跟随。可从托盘菜单关闭后再试。");
            ShowWindow(window, SW_SHOWNOACTIVATE);
            lastFrame.cat = -1;
            SetTimer(window, tickTimer, 32, nullptr);
            tick();
        } else {
            registerKeyboard(false);
            PlaySoundW(nullptr, nullptr, 0);
            KillTimer(window, tickTimer);
            ShowWindow(window, SW_HIDE);
        }
    }

    void corner() {
        POINT cursor{};
        GetCursorPos(&cursor);
        auto monitor = MonitorFromPoint(cursor, MONITOR_DEFAULTTONEAREST);
        MONITORINFO info{};
        info.cbSize = sizeof(info);
        if (!GetMonitorInfoW(monitor, &info)) return;
        UINT dpi = 96, vertical = 96;
        GetDpiForMonitor(monitor, MDT_EFFECTIVE_DPI, &dpi, &vertical);
        int w = MulDiv(320, dpi, 96), h = MulDiv(192, dpi, 96), margin = MulDiv(12, dpi, 96);
        SetWindowPos(window, HWND_TOPMOST, info.rcWork.right - w - margin, info.rcWork.bottom - h - margin,
                     w, h, SWP_NOACTIVATE);
        lastFrame.cat = -1;
    }

    void beginShift(Time clock) {
        if (scene.shift(style, clock)) {
            practiceBeat = -1;
            nextShift = clock + shiftInterval;
        }
    }

    bool render(Frame f) {
        if (f.cat == lastFrame.cat && f.action == lastFrame.action && f.index == lastFrame.index) return true;
        if (!painter.draw(window, f)) return false;
        lastFrame = f;
        return true;
    }

    void tick() {
        if (!visible) return;
        Time clock = now();
        scene.advance(clock);
        if (automatic && clock >= nextShift && !scene.busyShifting()) beginShift(clock);
        constexpr int beats[] = {0, 120, 270, 440, 560, 740};
        if (practiceBeat >= 0 && clock - practiceStart >= static_cast<Time>(beats[practiceBeat])) {
            scene.type(clock);
            if (++practiceBeat == 6) practiceBeat = -1;
        }
        Sound cue = scene.takeSound(clock);
        if (sound && cue != Sound::none)
            PlaySoundW(MAKEINTRESOURCEW(200 + static_cast<int>(cue)), module, SND_RESOURCE | SND_ASYNC | SND_NODEFAULT);
        if (!render(scene.frame(clock))) {
            KillTimer(window, tickTimer);
            error(L"无法绘制桌宠。请重新解压完整的 Windows 版。");
            PostMessageW(window, WM_CLOSE, 0, 0);
        }
    }

    void command(UINT id) {
        const Time clock = now();
        switch (id) {
        case Feed: show(true); scene.treat(clock); break;
        case Shift: show(true); beginShift(clock); break;
        case Corner: corner(); show(true); break;
        case ShowHide: if (hasTray || !visible) show(!visible); break;
        case Pass: if (hasTray) setPass(!pass); break;
        case Auto:
            automatic = !automatic; saveSetting(L"AutoShift", automatic);
            nextShift = clock + shiftInterval; break;
        case Sounds:
            sound = !sound; saveSetting(L"Sounds", sound);
            scene.silence();
            if (!sound) PlaySoundW(nullptr, nullptr, 0);
            break;
        case Follow: {
            bool enable = !following;
            if (!registerKeyboard(enable && visible)) {
                error(L"Windows 未能更改打字跟随设置，请重试。"); break;
            }
            following = enable;
            saveSetting(L"FollowTyping", following);
            break;
        }
        case Rotate: case Friendly: case Feisty: case Nuzzle:
            style = static_cast<Style>(id - Rotate); saveSetting(L"Style", static_cast<DWORD>(style)); break;
        case Quit: DestroyWindow(window); break;
        }
    }

    void menu(POINT at) {
        HMENU popup = CreatePopupMenu(), styles = CreatePopupMenu();
        if (!popup || !styles) { if (popup) DestroyMenu(popup); if (styles) DestroyMenu(styles); return; }
        AppendMenuW(popup, MF_STRING | MF_GRAYED, 0, scene.cat() ? L"值班中 · 西蒙斯" : L"值班中 · 信长");
        AppendMenuW(popup, MF_STRING, Feed, L"喂一块鱼饼干");
        AppendMenuW(popup, MF_STRING, Shift, L"交个班");
        const wchar_t* choices[] = {L"跟着猫咪轮换", L"友好碰爪", L"凶凶对峙", L"脸颊贴贴"};
        for (int i=0; i<4; ++i) AppendMenuW(styles, MF_STRING, Rotate+i, choices[i]);
        CheckMenuRadioItem(styles, Rotate, Nuzzle, Rotate+static_cast<int>(style), MF_BYCOMMAND);
        AppendMenuW(popup, MF_POPUP, reinterpret_cast<UINT_PTR>(styles), L"交班方式");
        auto option = [&](UINT id, const wchar_t* label, bool checked, bool enabled = true) {
            AppendMenuW(popup, MF_STRING | (checked ? MF_CHECKED : 0) | (enabled ? 0 : MF_GRAYED), id, label);
        };
        option(Sounds, L"互动音效", sound);
        option(Auto, L"每 15 分钟自动交班", automatic);
        AppendMenuW(popup, MF_SEPARATOR, 0, nullptr);
        option(ShowHide, visible ? L"隐藏桌宠" : L"显示桌宠", false, hasTray || !visible);
        AppendMenuW(popup, MF_STRING, Corner, L"移回屏幕右下角");
        option(Pass, L"鼠标穿透", pass, hasTray);
        option(Follow, L"跟随全局打字", following);
        AppendMenuW(popup, MF_SEPARATOR, 0, nullptr);
        AppendMenuW(popup, MF_STRING, Quit, L"退出猫交班");
        SetForegroundWindow(window);
        UINT id = TrackPopupMenu(popup, TPM_RETURNCMD | TPM_NONOTIFY | TPM_RIGHTBUTTON, at.x, at.y, 0, window, nullptr);
        PostMessageW(window, WM_NULL, 0, 0);
        DestroyMenu(popup);
        if (id) command(id);
    }

    void mouseDown(LPARAM position) {
        RECT r{};
        GetClientRect(window, &r);
        if (!r.right || !r.bottom) return;
        hit = {MulDiv(GET_X_LPARAM(position), artWidth, r.right), MulDiv(GET_Y_LPARAM(position), artHeight, r.bottom)};
        GetWindowRect(window, &r);
        origin = {r.left, r.top};
        GetCursorPos(&mouseStart);
        pressed = true; dragged = false; SetCapture(window);
    }

    void mouseMove() {
        if (!pressed) return;
        POINT cursor{}; GetCursorPos(&cursor);
        int dx = cursor.x - mouseStart.x, dy = cursor.y - mouseStart.y;
        int threshold = MulDiv(4, GetDpiForWindow(window), 96);
        if (std::abs(dx) >= threshold || std::abs(dy) >= threshold) dragged = true;
        if (dragged) SetWindowPos(window, nullptr, origin.x+dx, origin.y+dy, 0, 0,
                                   SWP_NOSIZE | SWP_NOZORDER | SWP_NOACTIVATE);
    }

    void mouseUp() {
        if (!pressed) return;
        pressed = false;
        ReleaseCapture();
        if (dragged) return;
        auto inside = [&](int x, int y, int w, int h) {
            return hit.x >= x && hit.x < x+w && hit.y >= y && hit.y < y+h;
        };
        Time clock = now();
        if (inside(293,150,32,34)) beginShift(clock);
        else if (inside(117,161,25,19)) scene.treat(clock);
        else if (inside(144,161,118,20) && !scene.busyShifting()) { practiceStart = clock; practiceBeat = 0; }
        else if (inside(75,48,250,158)) scene.pet(clock);
    }

    LRESULT message(UINT msg, WPARAM wParam, LPARAM lParam) {
        if (taskbarCreated && msg == taskbarCreated) { enableTray(); return 0; }
        switch (msg) {
        case WM_TIMER:
            if (wParam == tickTimer) tick();
            else if (wParam == trayRetry) enableTray();
            return 0;
        case WM_INPUT: rawInput(reinterpret_cast<HRAWINPUT>(lParam)); break; // Default procedure releases foreground input.
        case WM_MOUSEACTIVATE: return MA_NOACTIVATE;
        case WM_LBUTTONDOWN: mouseDown(lParam); return 0;
        case WM_MOUSEMOVE: mouseMove(); return 0;
        case WM_LBUTTONUP: mouseUp(); return 0;
        case WM_CAPTURECHANGED: pressed = false; return 0;
        case WM_CONTEXTMENU: {
            POINT p{GET_X_LPARAM(lParam), GET_Y_LPARAM(lParam)};
            if (p.x == -1 && p.y == -1) GetCursorPos(&p);
            menu(p); return 0;
        }
        case trayEvent: {
            auto event = LOWORD(lParam);
            bool open = trayV4 ? (event == WM_CONTEXTMENU || event == NIN_SELECT || event == NIN_KEYSELECT)
                               : (event == WM_RBUTTONUP || event == WM_LBUTTONUP);
            if (open) {
                POINT p{}; GetCursorPos(&p); menu(p);
            }
            return 0;
        }
        case WM_DPICHANGED: {
            auto* r = reinterpret_cast<const RECT*>(lParam);
            SetWindowPos(window, nullptr, r->left, r->top, MulDiv(320, LOWORD(wParam), 96),
                         MulDiv(192, HIWORD(wParam), 96), SWP_NOZORDER | SWP_NOACTIVATE);
            lastFrame.cat = -1; return 0;
        }
        case WM_DISPLAYCHANGE:
            if (!MonitorFromWindow(window, MONITOR_DEFAULTTONULL)) corner();
            return 0;
        case WM_CLOSE: DestroyWindow(window); return 0;
        case WM_DESTROY:
            visible = false; registerKeyboard(false); PlaySoundW(nullptr, nullptr, 0);
            Shell_NotifyIconW(NIM_DELETE, &tray); PostQuitMessage(0); return 0;
        }
        return DefWindowProcW(window, msg, wParam, lParam);
    }

    static LRESULT CALLBACK dispatch(HWND hwnd, UINT msg, WPARAM wParam, LPARAM lParam) {
        auto* self = reinterpret_cast<PetWindow*>(GetWindowLongPtrW(hwnd, GWLP_USERDATA));
        if (msg == WM_NCCREATE) {
            self = static_cast<PetWindow*>(reinterpret_cast<CREATESTRUCTW*>(lParam)->lpCreateParams);
            self->window = hwnd;
            SetWindowLongPtrW(hwnd, GWLP_USERDATA, reinterpret_cast<LONG_PTR>(self));
        }
        return self ? self->message(msg, wParam, lParam) : DefWindowProcW(hwnd, msg, wParam, lParam);
    }

public:
    explicit PetWindow(HINSTANCE h) : module(h), painter(h) {}
    int run() {
        DWORD savedStyle = readSetting(L"Style");
        if (savedStyle <= 3) style = static_cast<Style>(savedStyle);
        sound = readSetting(L"Sounds") == 1;
        following = readSetting(L"FollowTyping") == 1;
        automatic = readSetting(L"AutoShift") == 1;
        WNDCLASSW wc{};
        wc.hInstance = module; wc.lpfnWndProc = dispatch; wc.lpszClassName = className;
        wc.hIcon = LoadIconW(module, MAKEINTRESOURCEW(1)); wc.hCursor = LoadCursorW(nullptr, IDC_ARROW);
        if (!RegisterClassW(&wc)) return 1;
        if (!CreateWindowExW(WS_EX_LAYERED | WS_EX_TOPMOST | WS_EX_TOOLWINDOW | WS_EX_NOACTIVATE,
                             className, L"猫交班", WS_POPUP, 0, 0, 320, 192,
                             nullptr, nullptr, module, this)) return 1;
        corner();
        tray.cbSize = sizeof(tray); tray.hWnd = window; tray.uID = 1;
        tray.uFlags = NIF_MESSAGE | NIF_ICON | NIF_TIP | NIF_SHOWTIP;
        tray.uCallbackMessage = trayEvent; tray.hIcon = wc.hIcon;
        lstrcpyW(tray.szTip, L"猫交班 · CatShift");
        taskbarCreated = RegisterWindowMessageW(L"TaskbarCreated");
        enableTray(); show(true);
        MSG message{};
        int result;
        while ((result = GetMessageW(&message, nullptr, 0, 0)) > 0) {
            TranslateMessage(&message); DispatchMessageW(&message);
        }
        return result < 0 ? 1 : static_cast<int>(message.wParam);
    }
};

int checkResources(HINSTANCE module) {
    for (int cat=0; cat<2; ++cat) {
        for (int i=0; i<static_cast<int>(Action::count); ++i) {
            auto action = static_cast<Action>(i);
            int count = clip(action).frames;
            Sheet sheet;
            if (!sheet.load(module, sheetId(cat, action)) ||
                sheet.image->GetWidth() != UINT(std::min(count, sheetColumns)*artWidth) ||
                sheet.image->GetHeight() != UINT(((count+sheetColumns-1)/sheetColumns)*artHeight)) return 2;
        }
    }
    for (int i=201; i<=205; ++i) if (!FindResourceW(module, MAKEINTRESOURCEW(i), L"WAVE")) return 3;
    return 0;
}
} // namespace

int WINAPI wWinMain(HINSTANCE instance, HINSTANCE, PWSTR args, int) {
    Gdiplus::GdiplusStartupInput options;
    ULONG_PTR token{};
    if (Gdiplus::GdiplusStartup(&token, &options, nullptr) != Gdiplus::Ok) return 1;
    int status = 0;
    if (std::wcscmp(args, L"--self-check") == 0) {
        status = checkResources(instance);
    } else {
        HANDLE single = CreateMutexW(nullptr, FALSE, L"Local\\CatShift.DesktopPet");
        if (!single) status = 1;
        else {
            if (GetLastError() != ERROR_ALREADY_EXISTS) { PetWindow app(instance); status = app.run(); }
            CloseHandle(single);
        }
    }
    Gdiplus::GdiplusShutdown(token);
    return status;
}
