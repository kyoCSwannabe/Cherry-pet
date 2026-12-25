-- Pure LuaJIT FFI Win32 overlay adapter for LÖVE 11.5 (Windows x64/x86).
-- Provides:
--   1. Full-desktop borderless, always-on-top, per-pixel transparent overlay
--   2. Dynamic click-through toggling (WS_EX_TRANSPARENT)
--   3. Visible top-level application window ledges (EnumWindows + DWM bounds)
--   4. Fullscreen app detection on primary monitor
--   5. Strictly count-only anonymous global keyboard/mouse activity (Raw Input)
--   6. Windows system tray icon with localized native popup menu
--
-- Privacy note: keyboard/mouse Raw Input only increments integer counters.
-- Virtual key codes, scan codes, characters, and window titles are never
-- stored, logged, or transmitted.

local ffi = require("ffi")
local bit = require("bit")
local jit = require("jit")

local Win32 = {}
Win32.__index = Win32

ffi.cdef[[
    typedef void* HWND;
    typedef void* HMENU;
    typedef void* HINSTANCE;
    typedef void* HICON;
    typedef void* HCURSOR;
    typedef void* HBRUSH;
    typedef void* HRGN;
    typedef void* HANDLE;
    typedef unsigned long DWORD;
    typedef unsigned long ULONG;
    typedef unsigned short WORD;
    typedef unsigned char BYTE;
    typedef unsigned int UINT;
    typedef int BOOL;
    typedef long LONG;
    typedef long long LONG_PTR;
    typedef unsigned long long ULONG_PTR;
    typedef LONG_PTR LRESULT;
    typedef ULONG_PTR WPARAM;
    typedef LONG_PTR LPARAM;
    typedef wchar_t WCHAR;
    typedef const char* LPCSTR;
    typedef const wchar_t* LPCWSTR;
    typedef LRESULT (__stdcall *WNDPROC)(HWND, UINT, WPARAM, LPARAM);
    typedef BOOL (__stdcall *WNDENUMPROC)(HWND, LPARAM);

    typedef struct {
        LONG left;
        LONG top;
        LONG right;
        LONG bottom;
    } RECT;

    typedef struct {
        LONG x;
        LONG y;
    } POINT;

    typedef struct {
        int cxLeftWidth;
        int cxRightWidth;
        int cyTopHeight;
        int cyBottomHeight;
    } MARGINS;

    typedef struct {
        DWORD dwFlags;
        BOOL fEnable;
        HRGN hRgnBlur;
        BOOL fTransitionOnMaximized;
    } DWM_BLURBEHIND;

    typedef struct {
        UINT cbSize;
        UINT style;
        WNDPROC lpfnWndProc;
        int cbClsExtra;
        int cbWndExtra;
        HINSTANCE hInstance;
        HICON hIcon;
        HCURSOR hCursor;
        HBRUSH hbrBackground;
        LPCWSTR lpszMenuName;
        LPCWSTR lpszClassName;
        HICON hIconSm;
    } WNDCLASSEXW;

    typedef struct {
        HWND hwnd;
        UINT message;
        WPARAM wParam;
        LPARAM lParam;
        DWORD time;
        POINT pt;
    } MSG;

    typedef struct {
        WORD usUsagePage;
        WORD usUsage;
        DWORD dwFlags;
        HWND hwndTarget;
    } RAWINPUTDEVICE;

    typedef struct {
        DWORD dwType;
        DWORD dwSize;
        HANDLE hDevice;
        WPARAM wParam;
    } RAWINPUTHEADER;

    typedef struct {
        WORD usFlags;
        union {
            ULONG ulButtons;
            struct {
                WORD usButtonFlags;
                WORD usButtonData;
            };
        };
        ULONG ulRawButtons;
        LONG lLastX;
        LONG lLastY;
        ULONG ulExtraInformation;
    } RAWMOUSE;

    typedef struct {
        WORD MakeCode;
        WORD Flags;
        WORD Reserved;
        WORD VKey;
        UINT Message;
        ULONG ulExtraInformation;
    } RAWKEYBOARD;

    typedef struct {
        RAWINPUTHEADER header;
        union {
            RAWMOUSE mouse;
            RAWKEYBOARD keyboard;
            BYTE raw[64];
        } data;
    } RAWINPUT;

    typedef struct {
        DWORD cbSize;
        HWND hWnd;
        UINT uID;
        UINT uFlags;
        UINT uCallbackMessage;
        HICON hIcon;
        WCHAR szTip[128];
        DWORD dwState;
        DWORD dwStateMask;
        WCHAR szInfo[256];
        UINT uVersion;
        WCHAR szInfoTitle[64];
        DWORD dwInfoFlags;
        BYTE guidItem[16];
        HICON hBalloonIcon;
    } NOTIFYICONDATAW;

    // Kernel32
    HINSTANCE GetModuleHandleW(LPCWSTR lpModuleName);
    int MultiByteToWideChar(UINT CodePage, DWORD dwFlags, LPCSTR lpMultiByteStr, int cbMultiByte, WCHAR* lpWideCharStr, int cchWideChar);

    // User32
    HWND GetActiveWindow(void);
    HWND GetForegroundWindow(void);
    HWND FindWindowA(LPCSTR lpClassName, LPCSTR lpWindowName);
    BOOL SetWindowPos(HWND hWnd, HWND hWndInsertAfter, int X, int Y, int cx, int cy, UINT uFlags);
    BOOL ShowWindow(HWND hWnd, int nCmdShow);
    BOOL IsWindowVisible(HWND hWnd);
    BOOL IsIconic(HWND hWnd);
    BOOL GetWindowRect(HWND hWnd, RECT* lpRect);
    BOOL GetCursorPos(POINT* lpPoint);
    short GetAsyncKeyState(int vKey);
    int GetSystemMetrics(int nIndex);
    BOOL SystemParametersInfoW(UINT uiAction, UINT uiParam, void* pvParam, UINT fWinIni);
    int GetClassNameA(HWND hWnd, char* lpClassName, int nMaxCount);
    BOOL EnumWindows(WNDENUMPROC lpEnumFunc, LPARAM lParam);
    LONG_PTR GetWindowLongPtrW(HWND hWnd, int nIndex);
    LONG_PTR SetWindowLongPtrW(HWND hWnd, int nIndex, LONG_PTR dwNewLong);
    BOOL SetLayeredWindowAttributes(HWND hwnd, DWORD crKey, BYTE bAlpha, DWORD dwFlags);
    unsigned short RegisterClassExW(const WNDCLASSEXW* lpwcx);
    HWND CreateWindowExW(DWORD dwExStyle, LPCWSTR lpClassName, LPCWSTR lpWindowName, DWORD dwStyle,
                         int X, int Y, int nWidth, int nHeight, HWND hWndParent, HMENU hMenu,
                         HINSTANCE hInstance, void* lpParam);
    BOOL DestroyWindow(HWND hWnd);
    LRESULT DefWindowProcW(HWND hWnd, UINT Msg, WPARAM wParam, LPARAM lParam);
    BOOL PeekMessageW(MSG* lpMsg, HWND hWnd, UINT wMsgFilterMin, UINT wMsgFilterMax, UINT wRemoveMsg);
    BOOL TranslateMessage(const MSG* lpMsg);
    LRESULT DispatchMessageW(const MSG* lpMsg);
    BOOL RegisterRawInputDevices(const RAWINPUTDEVICE* pRawInputDevices, UINT uiNumDevices, UINT cbSize);
    UINT GetRawInputData(HANDLE hRawInput, UINT uiCommand, void* pData, UINT* pcbSize, UINT cbSizeHeader);
    HICON LoadIconW(HINSTANCE hInstance, LPCWSTR lpIconName);
    HMENU CreatePopupMenu(void);
    BOOL AppendMenuW(HMENU hMenu, UINT uFlags, ULONG_PTR uIDNewItem, LPCWSTR lpNewItem);
    BOOL TrackPopupMenu(HMENU hMenu, UINT uFlags, int x, int y, int nReserved, HWND hWnd, const RECT* prcRect);
    BOOL DestroyMenu(HMENU hMenu);
    BOOL SetForegroundWindow(HWND hWnd);
    BOOL PostMessageW(HWND hWnd, UINT Msg, WPARAM wParam, LPARAM lParam);

    // Gdi32
    HRGN CreateRectRgn(int x1, int y1, int x2, int y2);
    BOOL DeleteObject(void* ho);

    // Dwmapi
    long DwmExtendFrameIntoClientArea(HWND hWnd, const MARGINS* pMarInset);
    long DwmEnableBlurBehindWindow(HWND hWnd, const DWM_BLURBEHIND* pBlurBehind);
    long DwmGetWindowAttribute(HWND hwnd, DWORD dwAttribute, void* pvAttribute, DWORD cbAttribute);
    long DwmSetWindowAttribute(HWND hwnd, DWORD dwAttribute, const void* pvAttribute, DWORD cbAttribute);

    // Shell32
    BOOL Shell_NotifyIconW(DWORD dwMessage, NOTIFYICONDATAW* lpData);
    long SHQueryUserNotificationState(int* pquns);
]]

local user32 = ffi.load("user32")
local kernel32 = ffi.load("kernel32")
local gdi32 = ffi.load("gdi32")
local dwmapi = ffi.load("dwmapi")
local shell32 = ffi.load("shell32")

-- Constants
local GWL_STYLE = -16
local GWL_EXSTYLE = -20

local WS_POPUP = 0x80000000
local WS_VISIBLE = 0x10000000
local WS_EX_TOPMOST = 0x00000008
local WS_EX_TRANSPARENT = 0x00000020
local WS_EX_TOOLWINDOW = 0x00000080
local WS_EX_LAYERED = 0x00080000
local WS_EX_NOACTIVATE = 0x08000000

local LWA_ALPHA = 0x00000002
local LWA_COLORKEY = 0x00000001

local HWND_TOPMOST = ffi.cast("HWND", -1)
local HWND_MESSAGE = ffi.cast("HWND", -3)
local SWP_NOACTIVATE = 0x0010
local SWP_SHOWWINDOW = 0x0040
local SWP_FRAMECHANGED = 0x0020
local SW_HIDE = 0
local SW_SHOWNOACTIVATE = 4

local SM_CXSCREEN = 0
local SM_CYSCREEN = 1
local SPI_GETWORKAREA = 0x0030

local DWM_BB_ENABLE = 0x00000001
local DWM_BB_BLURREGION = 0x00000002
local DWMWA_TRANSITIONS_FORCEDISABLED = 3
local DWMWA_EXTENDED_FRAME_BOUNDS = 9
local DWMWA_CLOAKED = 14
local DWMWA_WINDOW_CORNER_PREFERENCE = 33
local DWMWCP_DONOTROUND = 1

local PM_REMOVE = 0x0001
local WM_INPUT = 0x00FF
local WM_NULL = 0x0000
local WM_LBUTTONUP = 0x0202
local WM_LBUTTONDBLCLK = 0x0203
local WM_RBUTTONUP = 0x0205
local WM_APP = 0x8000
local WM_TRAY = WM_APP + 1

local RID_INPUT = 0x10000003
local RIDEV_INPUTSINK = 0x00000100
local RIM_TYPEMOUSE = 0
local RIM_TYPEKEYBOARD = 1
local RI_KEY_BREAK = 0x0001
local RI_MOUSE_ANY_DOWN = 0x0015 -- LEFT_DOWN (0x01) | RIGHT_DOWN (0x04) | MIDDLE_DOWN (0x10)

local NIM_ADD = 0x00000000
local NIM_MODIFY = 0x00000001
local NIM_DELETE = 0x00000002
local NIF_MESSAGE = 0x00000001
local NIF_ICON = 0x00000002
local NIF_TIP = 0x00000004

local MF_STRING = 0x0000
local MF_SEPARATOR = 0x0800
local TPM_RIGHTBUTTON = 0x0002
local TPM_RETURNCMD = 0x0100
local TPM_NONOTIFY = 0x0080

local CMD_TOGGLE_VISIBLE = 1001
local CMD_TOGGLE_TRACKING = 1002
local CMD_QUIT = 1003

local QUNS_RUNNING_D3D_FULL_SCREEN = 3
local QUNS_PRESENTATION_MODE = 4

local CP_UTF8 = 65001

local IGNORED_CLASSES = {
    Progman = true,
    WorkerW = true,
    Shell_TrayWnd = true,
    Shell_SecondaryTrayWnd = true,
    ["Windows.UI.Core.CoreWindow"] = true,
    ["ApplicationFrameWindow"] = false,
}

local function toWide(str)
    str = str or ""
    local needed = kernel32.MultiByteToWideChar(CP_UTF8, 0, str, #str, nil, 0)
    local buf = ffi.new("WCHAR[?]", needed + 1)
    if needed > 0 then
        kernel32.MultiByteToWideChar(CP_UTF8, 0, str, #str, buf, needed)
    end
    buf[needed] = 0
    return buf
end

local function copyWideInto(dst, maxChars, str)
    local w = toWide(str)
    local i = 0
    while i < maxChars - 1 do
        dst[i] = w[i]
        if w[i] == 0 then break end
        i = i + 1
    end
    dst[maxChars - 1] = 0
end

local function getWindowClassName(hwnd)
    local buf = ffi.new("char[128]")
    local len = user32.GetClassNameA(hwnd, buf, 128)
    if len <= 0 then return "" end
    return ffi.string(buf, len)
end

function Win32.new()
    return setmetatable({
        hwnd = nil,
        msgHwnd = nil,
        wndProcCb = nil,
        enumCb = nil,
        classNameW = nil,
        isOverlay = false,
        mode = "colorkey",
        rawInputOk = false,
        trayOk = false,
        clickThrough = false,
        overlayVisible = true,
        trayVisible = true,
        trayPaused = false,
        trayAdded = false,
        nid = nil,
        rawBuf = ffi.new("BYTE[128]"),
        rawSize = ffi.new("UINT[1]"),
        msgStruct = ffi.new("MSG"),
        cursorPt = ffi.new("POINT"),
        rectBuf = ffi.new("RECT"),
        cloakedBuf = ffi.new("DWORD[1]"),
        qunsBuf = ffi.new("int[1]"),

        bounds = { x = 0, y = 0, w = 1280, h = 720 },
        workArea = { x = 0, y = 0, w = 1280, h = 680 },

        pendingKeys = 0,
        pendingClicks = 0,
        pendingCommands = {},
        pendingTrayMenu = false,
        prevKeyDown = {},
        prevMouseDown = { false, false, false },
        keyPollAccum = 0,
        ledgeTimer = 0,
        fullscreenTimer = 0,
        fullscreenActive = false,
        labels = {
            show = "Show Cherry",
            hide = "Hide Cherry",
            pause = "Pause Tracking",
            resume = "Resume Tracking",
            quit = "Quit",
            tip = "Cherry",
        },
    }, Win32)
end

function Win32:refreshBounds()
    local sw = user32.GetSystemMetrics(SM_CXSCREEN)
    local sh = user32.GetSystemMetrics(SM_CYSCREEN)
    if sw <= 0 or sh <= 0 then return end
    self.bounds = { x = 0, y = 0, w = sw, h = sh }

    local rc = ffi.new("RECT")
    if user32.SystemParametersInfoW(SPI_GETWORKAREA, 0, rc, 0) ~= 0 then
        self.workArea = {
            x = tonumber(rc.left),
            y = tonumber(rc.top),
            w = tonumber(rc.right - rc.left),
            h = tonumber(rc.bottom - rc.top),
        }
    else
        self.workArea = { x = 0, y = 0, w = sw, h = sh - 40 }
    end
end

function Win32:getBounds()
    return self.bounds, self.workArea
end

function Win32:setMenuLabels(labels)
    if not labels then return end
    for k, v in pairs(labels) do
        self.labels[k] = v
    end
    if self.trayAdded and self.nid and self.labels.tip then
        copyWideInto(self.nid.szTip, 128, self.labels.tip)
        shell32.Shell_NotifyIconW(NIM_MODIFY, self.nid)
    end
end

function Win32:setTrayState(visible, paused)
    self.trayVisible = not not visible
    self.trayPaused = not not paused
end

function Win32:init(windowTitle, opts)
    opts = opts or {}
    self:refreshBounds()

    -- Size the overlay 1px shorter than full screen height so Windows Shell
    -- does not classify it as a fullscreen app and hide/shift the taskbar.
    local overlayW = self.bounds.w
    local overlayH = math.max(100, self.bounds.h - 1)

    -- Resize via LÖVE/SDL2 FIRST so the OpenGL framebuffer and viewport match!
    love.window.setMode(overlayW, overlayH, {
        borderless = true,
        resizable = false,
        x = self.bounds.x,
        y = self.bounds.y,
        vsync = 1,
        msaa = 0,
        highdpi = false,
        usedpiscale = false,
    })

    -- Locate LÖVE's main SDL2 window
    self.hwnd = user32.FindWindowA("SDL_app", windowTitle)
    if self.hwnd == nil then
        self.hwnd = user32.GetActiveWindow()
    end
    if self.hwnd == nil then
        return false, "Could not locate LÖVE window HWND"
    end

    -- Apply borderless popup + always-on-top toolwindow + layered + no-activate
    -- so there is no taskbar button and dragging/clicking won't steal focus.
    local style = bit.bor(WS_POPUP, WS_VISIBLE)
    user32.SetWindowLongPtrW(self.hwnd, GWL_STYLE, style)

    local exStyle = user32.GetWindowLongPtrW(self.hwnd, GWL_EXSTYLE)
    exStyle = bit.bor(tonumber(exStyle), WS_EX_TOPMOST, WS_EX_TOOLWINDOW, WS_EX_LAYERED, WS_EX_NOACTIVATE)
    user32.SetWindowLongPtrW(self.hwnd, GWL_EXSTYLE, exStyle)

    user32.SetWindowPos(
        self.hwnd,
        HWND_TOPMOST,
        self.bounds.x,
        self.bounds.y,
        overlayW,
        overlayH,
        bit.bor(SWP_NOACTIVATE, SWP_FRAMECHANGED)
    )

    -- Disable Windows 11 rounded corners and hide/show zoom transitions
    local noRound = ffi.new("int[1]", DWMWCP_DONOTROUND)
    local noTrans = ffi.new("int[1]", 1)
    pcall(function()
        dwmapi.DwmSetWindowAttribute(self.hwnd, DWMWA_WINDOW_CORNER_PREFERENCE, noRound, ffi.sizeof(noRound))
        dwmapi.DwmSetWindowAttribute(self.hwnd, DWMWA_TRANSITIONS_FORCEDISABLED, noTrans, ffi.sizeof(noTrans))
    end)

    -- Default to rock-solid LWA_COLORKEY transparency (pure magenta RGB(255,0,255)).
    -- Experimental `--dwm` flag opts into DwmEnableBlurBehindWindow (without LWA_ALPHA).
    if opts.useDwm then
        local okAlpha = self:enableDwmTransparency()
        if not okAlpha then
            self.mode = "colorkey"
            user32.SetLayeredWindowAttributes(self.hwnd, 0x00FF00FF, 0, LWA_COLORKEY)
        end
    else
        self.mode = "colorkey"
        user32.SetLayeredWindowAttributes(self.hwnd, 0x00FF00FF, 0, LWA_COLORKEY)
    end

    self.isOverlay = true
    self:setClickThrough(true)

    -- Create hidden message-only window for system tray icon.
    -- Note: Global count-only typing/click activity uses GetAsyncKeyState edge
    -- polling inside poll() because SDL2's love.event.pump() consumes WM_INPUT
    -- messages on this thread before love.update() runs.
    self:initMessageWindow()
    self.rawInputOk = true
    self.trayOk = self:initTrayIcon()

    self.activeLedges = nil
    local enumFn = function(hwnd, _lp)
        local ledges = self.activeLedges
        if not ledges or #ledges >= 24 then return 0 end
        if hwnd == self.hwnd then return 1 end
        if user32.IsWindowVisible(hwnd) == 0 then return 1 end
        if user32.IsIconic(hwnd) ~= 0 then return 1 end

        self.cloakedBuf[0] = 0
        if dwmapi.DwmGetWindowAttribute(hwnd, DWMWA_CLOAKED, self.cloakedBuf, 4) == 0 and self.cloakedBuf[0] ~= 0 then
            return 1
        end

        local cls = getWindowClassName(hwnd)
        if IGNORED_CLASSES[cls] then return 1 end

        local rc = self.rectBuf
        local got = dwmapi.DwmGetWindowAttribute(hwnd, DWMWA_EXTENDED_FRAME_BOUNDS, rc, ffi.sizeof(rc))
        if got ~= 0 then
            if user32.GetWindowRect(hwnd, rc) == 0 then return 1 end
        end

        local wa = self.workArea
        local left = tonumber(rc.left)
        local top = tonumber(rc.top)
        local right = tonumber(rc.right)
        local bottom = tonumber(rc.bottom)
        local w = right - left
        local h = bottom - top

        if w < 140 or h < 60 then return 1 end
        if top < wa.y + 40 or top > wa.y + wa.h - 24 then return 1 end

        local cl = math.max(left, wa.x)
        local cr = math.min(right, wa.x + wa.w)
        if cr - cl >= 100 then
            ledges[#ledges + 1] = {
                id = "win_" .. tostring(tonumber(ffi.cast("uintptr_t", hwnd))),
                x = cl,
                y = top,
                w = cr - cl,
            }
        end
        return 1
    end
    jit.off(enumFn, true)
    self.enumCb = ffi.cast("WNDENUMPROC", enumFn)

    return true
end

function Win32:enableDwmTransparency()
    local rgn = gdi32.CreateRectRgn(0, 0, -1, -1)
    if rgn == nil then return false end

    local bb = ffi.new("DWM_BLURBEHIND")
    bb.dwFlags = bit.bor(DWM_BB_ENABLE, DWM_BB_BLURREGION)
    bb.fEnable = 1
    bb.hRgnBlur = rgn
    bb.fTransitionOnMaximized = 0

    local hr = dwmapi.DwmEnableBlurBehindWindow(self.hwnd, bb)
    gdi32.DeleteObject(rgn)

    -- Do NOT call SetLayeredWindowAttributes(..., LWA_ALPHA) here — it breaks
    -- DWM per-pixel alpha compositing of OpenGL framebuffers on Windows 10/11.
    self.mode = "dwm"
    return hr == 0
end

function Win32:initMessageWindow()
    local hInstance = kernel32.GetModuleHandleW(nil)
    self.classNameW = toWide("CherryPetMsgWindowClass")

    -- Handle WM_TRAY here because SDL2's love.event.pump() dispatches thread
    -- messages before love.update() runs. Only set simple flags here; open the
    -- popup menu safely inside Win32:poll().
    local this = self
    local wndProcFn = function(hwnd, msg, wParam, lParam)
        if msg == WM_TRAY then
            local ev = tonumber(bit.band(tonumber(lParam), 0xFFFF))
            if ev == WM_LBUTTONUP or ev == WM_LBUTTONDBLCLK then
                this.pendingCommands[#this.pendingCommands + 1] = "toggle_visible"
            elseif ev == WM_RBUTTONUP then
                this.pendingTrayMenu = true
            end
            return 0
        end
        return user32.DefWindowProcW(hwnd, msg, wParam, lParam)
    end
    jit.off(wndProcFn, true)
    self.wndProcCb = ffi.cast("WNDPROC", wndProcFn)

    local wc = ffi.new("WNDCLASSEXW")
    wc.cbSize = ffi.sizeof("WNDCLASSEXW")
    wc.lpfnWndProc = self.wndProcCb
    wc.hInstance = hInstance
    wc.lpszClassName = self.classNameW
    user32.RegisterClassExW(wc)

    self.msgHwnd = user32.CreateWindowExW(
        0,
        self.classNameW,
        toWide("CherryPetMsg"),
        0,
        0, 0, 0, 0,
        HWND_MESSAGE,
        nil,
        hInstance,
        nil
    )
end

-- Strictly anonymous, count-only global keyboard & mouse click edge polling.
-- Never maps, logs, stores, or transmits which key was pressed — only detects
-- up->down transitions and increments integer counters.
local MOUSE_VKS = { 0x01, 0x02, 0x04 } -- left, right, middle buttons
function Win32:pollActivityCounts()
    local clicks = 0
    for i = 1, 3 do
        local down = bit.band(tonumber(user32.GetAsyncKeyState(MOUSE_VKS[i])), 0x8000) ~= 0
        if down and not self.prevMouseDown[i] then
            clicks = clicks + 1
        end
        self.prevMouseDown[i] = down
    end

    local keys = 0
    local prev = self.prevKeyDown
    -- Scan standard virtual key codes excluding mouse buttons (0x01..0x07)
    -- and generic modifier duplicates (0x10..0x12; L/R variants exist at 0xA0..0xA5).
    for vk = 0x08, 0xFE do
        if vk < 0x10 or vk > 0x12 then
            local down = bit.band(tonumber(user32.GetAsyncKeyState(vk)), 0x8000) ~= 0
            if down and not prev[vk] then
                keys = keys + 1
            end
            prev[vk] = down
        end
    end
    return keys, clicks
end

function Win32:registerRawInput()
    if self.msgHwnd == nil then return false end
    local rids = ffi.new("RAWINPUTDEVICE[2]")
    -- Keyboard (count-only key-down events; VKey/MakeCode never inspected)
    rids[0].usUsagePage = 0x01
    rids[0].usUsage = 0x06
    rids[0].dwFlags = RIDEV_INPUTSINK
    rids[0].hwndTarget = self.msgHwnd
    -- Mouse (count-only button-down events)
    rids[1].usUsagePage = 0x01
    rids[1].usUsage = 0x02
    rids[1].dwFlags = RIDEV_INPUTSINK
    rids[1].hwndTarget = self.msgHwnd

    return user32.RegisterRawInputDevices(rids, 2, ffi.sizeof("RAWINPUTDEVICE")) ~= 0
end

function Win32:handleRawInput(hRawInput)
    if hRawInput == nil or hRawInput == 0 then return end
    local hdrSize = ffi.sizeof("RAWINPUTHEADER")
    self.rawSize[0] = ffi.sizeof(self.rawBuf)
    local bytes = user32.GetRawInputData(
        ffi.cast("HANDLE", hRawInput),
        RID_INPUT,
        self.rawBuf,
        self.rawSize,
        hdrSize
    )
    if bytes == 0 or bytes == 0xFFFFFFFF then return end

    local raw = ffi.cast("RAWINPUT*", self.rawBuf)
    local dwType = tonumber(raw.header.dwType)
    if dwType == RIM_TYPEKEYBOARD then
        -- ONLY check break flag (key-down vs key-up). Never read VKey or MakeCode.
        local flags = tonumber(raw.data.keyboard.Flags)
        if bit.band(flags, RI_KEY_BREAK) == 0 then
            self.pendingKeys = self.pendingKeys + 1
        end
    elseif dwType == RIM_TYPEMOUSE then
        local btnFlags = tonumber(raw.data.mouse.usButtonFlags)
        if bit.band(btnFlags, RI_MOUSE_ANY_DOWN) ~= 0 then
            self.pendingClicks = self.pendingClicks + 1
        end
    end
end

function Win32:initTrayIcon()
    if self.msgHwnd == nil then return false end
    local nid = ffi.new("NOTIFYICONDATAW")
    nid.cbSize = ffi.sizeof("NOTIFYICONDATAW")
    nid.hWnd = self.msgHwnd
    nid.uID = 1
    nid.uFlags = bit.bor(NIF_MESSAGE, NIF_ICON, NIF_TIP)
    nid.uCallbackMessage = WM_TRAY
    -- IDI_APPLICATION = MAKEINTRESOURCEW(32512)
    nid.hIcon = user32.LoadIconW(nil, ffi.cast("LPCWSTR", 32512))
    copyWideInto(nid.szTip, 128, self.labels.tip or "Desk Slime")

    if shell32.Shell_NotifyIconW(NIM_ADD, nid) ~= 0 then
        self.nid = nid
        self.trayAdded = true
        return true
    end
    return false
end

function Win32:showTrayMenu()
    if self.msgHwnd == nil then return end
    local menu = user32.CreatePopupMenu()
    if menu == nil then return end

    local visLabel = self.trayVisible and self.labels.hide or self.labels.show
    local trkLabel = self.trayPaused and self.labels.resume or self.labels.pause

    user32.AppendMenuW(menu, MF_STRING, CMD_TOGGLE_VISIBLE, toWide(visLabel))
    user32.AppendMenuW(menu, MF_STRING, CMD_TOGGLE_TRACKING, toWide(trkLabel))
    user32.AppendMenuW(menu, MF_SEPARATOR, 0, nil)
    user32.AppendMenuW(menu, MF_STRING, CMD_QUIT, toWide(self.labels.quit))

    user32.GetCursorPos(self.cursorPt)
    user32.SetForegroundWindow(self.msgHwnd)
    local cmd = user32.TrackPopupMenu(
        menu,
        bit.bor(TPM_RIGHTBUTTON, TPM_RETURNCMD, TPM_NONOTIFY),
        self.cursorPt.x,
        self.cursorPt.y,
        0,
        self.msgHwnd,
        nil
    )
    user32.PostMessageW(self.msgHwnd, WM_NULL, 0, 0)
    user32.DestroyMenu(menu)

    if cmd == CMD_TOGGLE_VISIBLE then
        self.pendingCommands[#self.pendingCommands + 1] = "toggle_visible"
    elseif cmd == CMD_TOGGLE_TRACKING then
        self.pendingCommands[#self.pendingCommands + 1] = "toggle_tracking"
    elseif cmd == CMD_QUIT then
        self.pendingCommands[#self.pendingCommands + 1] = "quit"
    end
end

function Win32:getCursorPos()
    if user32.GetCursorPos(self.cursorPt) ~= 0 then
        return tonumber(self.cursorPt.x) - self.bounds.x, tonumber(self.cursorPt.y) - self.bounds.y
    end
    return -1, -1
end

function Win32:setClickThrough(enabled)
    enabled = not not enabled
    if self.hwnd == nil or self.clickThrough == enabled then return end
    self.clickThrough = enabled
    -- Always preserve WS_EX_LAYERED / TOPMOST / TOOLWINDOW / NOACTIVATE so
    -- transparency can never be accidentally stripped.
    local exStyle = tonumber(user32.GetWindowLongPtrW(self.hwnd, GWL_EXSTYLE))
    exStyle = bit.bor(exStyle, WS_EX_TOPMOST, WS_EX_TOOLWINDOW, WS_EX_LAYERED, WS_EX_NOACTIVATE)
    if enabled then
        exStyle = bit.bor(exStyle, WS_EX_TRANSPARENT)
    else
        exStyle = bit.band(exStyle, bit.bnot(WS_EX_TRANSPARENT))
    end
    user32.SetWindowLongPtrW(self.hwnd, GWL_EXSTYLE, exStyle)
end

function Win32:setOverlayVisible(visible)
    visible = not not visible
    if self.hwnd == nil or self.overlayVisible == visible then return end
    self.overlayVisible = visible
    if visible then
        local overlayH = math.max(100, self.bounds.h - 1)
        if self.mode == "colorkey" then
            user32.SetLayeredWindowAttributes(self.hwnd, 0x00FF00FF, 0, LWA_COLORKEY)
        end
        user32.ShowWindow(self.hwnd, SW_SHOWNOACTIVATE)
        user32.SetWindowPos(
            self.hwnd, HWND_TOPMOST,
            self.bounds.x, self.bounds.y, self.bounds.w, overlayH,
            bit.bor(SWP_NOACTIVATE, SWP_SHOWWINDOW)
        )
    else
        user32.ShowWindow(self.hwnd, SW_HIDE)
    end
end

function Win32:queryWindowLedges()
    if not self.enumCb then return {} end
    local ledges = {}
    self.activeLedges = ledges
    user32.EnumWindows(self.enumCb, 0)
    self.activeLedges = nil
    return ledges
end
jit.off(Win32.queryWindowLedges, true)

function Win32:checkFullscreenActive()
    -- Do NOT treat QUNS_BUSY (2) as fullscreen — Windows returns it frequently
    -- during normal desktop work, which would falsely hide the overlay.
    self.qunsBuf[0] = 0
    if shell32.SHQueryUserNotificationState(self.qunsBuf) == 0 then
        local st = tonumber(self.qunsBuf[0])
        if st == QUNS_RUNNING_D3D_FULL_SCREEN or st == QUNS_PRESENTATION_MODE then
            local fg = user32.GetForegroundWindow()
            if fg ~= nil and fg ~= self.hwnd then
                local cls = getWindowClassName(fg)
                if not IGNORED_CLASSES[cls] then
                    return true
                end
            end
        end
    end

    -- Check true borderless fullscreen windows covering the entire primary monitor
    local fg = user32.GetForegroundWindow()
    if fg == nil or fg == self.hwnd then return false end
    local cls = getWindowClassName(fg)
    if IGNORED_CLASSES[cls] then return false end
    if user32.GetWindowRect(fg, self.rectBuf) == 0 then return false end

    local b = self.bounds
    local tol = 1
    return tonumber(self.rectBuf.left) <= b.x + tol
        and tonumber(self.rectBuf.top) <= b.y + tol
        and tonumber(self.rectBuf.right) >= b.x + b.w - tol
        and tonumber(self.rectBuf.bottom) >= b.y + b.h - tol
end

function Win32:poll(dt)
    if self.pendingTrayMenu then
        self.pendingTrayMenu = false
        self:showTrayMenu()
    end

    -- Drain any remaining tray/window messages not already handled by SDL2
    if self.msgHwnd ~= nil then
        local drained = 0
        while drained < 64 and user32.PeekMessageW(self.msgStruct, self.msgHwnd, 0, 0, PM_REMOVE) ~= 0 do
            drained = drained + 1
            local msg = tonumber(self.msgStruct.message)
            if msg == WM_TRAY then
                local ev = tonumber(bit.band(tonumber(self.msgStruct.lParam), 0xFFFF))
                if ev == WM_LBUTTONUP or ev == WM_LBUTTONDBLCLK then
                    self.pendingCommands[#self.pendingCommands + 1] = "toggle_visible"
                elseif ev == WM_RBUTTONUP then
                    self:showTrayMenu()
                end
            else
                user32.TranslateMessage(self.msgStruct)
                user32.DispatchMessageW(self.msgStruct)
            end
        end
    end

    -- Poll anonymous count-only keyboard/mouse activity
    local polledKeys, polledClicks = self:pollActivityCounts()
    self.pendingKeys = self.pendingKeys + polledKeys
    self.pendingClicks = self.pendingClicks + polledClicks

    -- Throttle EnumWindows (4 Hz) and fullscreen detection (2 Hz)
    local ledges = nil
    self.ledgeTimer = self.ledgeTimer - dt
    if self.ledgeTimer <= 0 then
        self.ledgeTimer = 0.25
        self:refreshBounds()
        ledges = self:queryWindowLedges()
    end

    self.fullscreenTimer = self.fullscreenTimer - dt
    if self.fullscreenTimer <= 0 then
        self.fullscreenTimer = 0.5
        self.fullscreenActive = self:checkFullscreenActive()
    end

    local keys = self.pendingKeys
    local clicks = self.pendingClicks
    local cmds = self.pendingCommands
    self.pendingKeys = 0
    self.pendingClicks = 0
    self.pendingCommands = {}

    return {
        keyCount = keys,
        clickCount = clicks,
        commands = cmds,
        ledges = ledges,
        fullscreenActive = self.fullscreenActive,
    }
end
jit.off(Win32.poll, true)

function Win32:shutdown()
    if self.trayAdded and self.nid then
        shell32.Shell_NotifyIconW(NIM_DELETE, self.nid)
        self.trayAdded = false
    end
    if self.msgHwnd ~= nil then
        user32.DestroyWindow(self.msgHwnd)
        self.msgHwnd = nil
    end
    if self.wndProcCb then
        self.wndProcCb:free()
        self.wndProcCb = nil
    end
    if self.enumCb then
        self.enumCb:free()
        self.enumCb = nil
    end
end

return Win32
