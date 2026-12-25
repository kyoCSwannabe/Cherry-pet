# Cherry — v1 Design Spec

Windows desktop virtual pet built with **Lua + LÖVE 11.5**.

## Goals (v1 Vertical Slice)
- Lightweight, cozy Windows desktop companion (**Cherry**) that lives on the taskbar and open application window ledges.
- Rewards real desktop work via **anonymous, count-only** global keyboard and mouse activity.
- Clean separation between the pure-Lua simulation core (`src/core/`), Windows OS layer (`src/platform/`), rendering (`src/render/`), and UI (`src/ui/`) so a future mobile port can reuse the core simulation.

## Platform & Overlay Architecture
- **Runtime**: LÖVE `11.5` (`love .` in dev, fused standalone `.exe` for release).
- **Window model**: Full-desktop borderless, always-on-top transparent overlay (`1920x1079` style: `h - 1` so Windows Shell doesn't treat it as fullscreen), with dynamic click-through (`WS_EX_LAYERED` + toggled `WS_EX_TRANSPARENT`) whenever the cursor is outside interactive regions. Uses `LWA_COLORKEY` by default (`--dwm` opt-in for experimental DWM alpha).
- **Surfaces**: Primary monitor work area, taskbar top edge, and visible top-level application window ledges (queried via `EnumWindows` + `DwmGetWindowAttribute(DWMWA_EXTENDED_FRAME_BOUNDS)`), with fallback to the screen bottom.
- **Desktop etiquette**: Auto-hides and pauses rendering when a fullscreen app or game is active on the primary monitor (ignoring `QUNS_BUSY`).
- **OS integration**: Pure LuaJIT FFI behind `src/platform/win32_overlay.lua`, with `jit.off` on callback boundaries and `GetAsyncKeyState` edge polling for anonymous count-only global typing/click detection (avoids SDL2's `love.event.pump()` consuming `WM_INPUT`).

## Pet, Theme, Progression & Catalog
- **Pet**: **Cherry** — 48x48 animated chibi biker pixel-art character with distinct `idle`, `idle_2`, `walk_1`, `walk_2`, `blink`, `happy`, `tap`, `eat`, `sleep`, `grumpy`, and `drag` frames.
- **Theme**: Dark berry-plum panels with cherry-pink borders/buttons and mint-aqua visor accents matching Cherry's sprite palette.
- **Catalog** (EN/ES localized, PNG overrides supported in `assets/sprites/`):
  - 4 hats: `cherry_bow`, `cat_ears`, `sprout_hat`, `mini_crown`
  - 4 foods: `berry`, `boba_tea`, `cherry_pie`, `ramen`
  - 3 toys: `ball`, `mini_tire`, `paper_star`
- **Needs**: `hunger`, `mood`, `energy` (0–100). Gentle decay while open; **never dies**. Low needs make Cherry grumpy or sleepy and lower the XP/coin multiplier until cared for. Progress pauses when the app is closed.
- **Play**: Direct desktop physics (left-drag to pick up and toss, click/rub to pet, drop foods for Cherry to eat, toss bouncy toys for Cherry to chase and bat).

## Global Activity Tracking & Privacy
- **Sole XP/coin earning channel**: global keyboard and mouse button activity via anonymous rising-edge `GetAsyncKeyState` polling.
- **Privacy guarantee**: Strictly **count-only anonymous events**. Key codes, characters, and window text are never mapped, stored, logged, or transmitted.
- **Feel & fairness**: Live tap/bounce/cherry-ring combo glow, anti-spam rate cap, and a pause toggle in Settings and the system tray.

## UI, Controls & Localization
- **Direct controls**: Left-drag Cherry/toy to move & toss; click or rub Cherry to pet; right-click Cherry for context menu.
- **Floating panels**: Tabbed Shop (`Food`/`Hats`/`Toys`), Closet, Stats, and Settings.
- **System tray icon**: Show/Hide Cherry, Pause/Resume Tracking, Quit.
- **Languages**: English (`en`) and Spanish (`es`) only, switchable in Settings.

## Persistence
- Local versioned JSON save (`save.json` in `love.filesystem`, identity `CherryPet`).
- Autosaved every 30 seconds and on quit, written via temp file + atomic replace.
- Includes a **Reset Save** action with confirmation in Settings.
