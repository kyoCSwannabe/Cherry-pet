# Cherry

A cozy Windows desktop virtual pet built with **Lua + LÖVE 11.5**.  
Cherry roams along your taskbar and open application window ledges, reacts to your typing and clicks with bouncy animations and cherry-pink combo rings, and lets you dress her up, feed her treats, and toss toys right on your desktop.

## Features
- **Always-on-top transparent overlay** with dynamic click-through outside Cherry, props, and open UI panels.
- **Window-ledge & taskbar physics** — pick Cherry up, drag and toss her, or let her walk across open window titlebars.
- **Privacy-first activity rewards** — global keyboard and mouse click detection is strictly **anonymous and count-only**. Key codes, characters, and window contents are never read, stored, logged, or transmitted.
- **Cherry-themed shop & closet**:
  - Hats: *Cherry Bow*, *Cat Ears*, *Sprout Hat*, *Gold Crown*
  - Food: *Sweet Berry*, *Iced Boba*, *Cherry Pie*, *Hot Ramen*
  - Toys: *Bouncy Ball*, *Mini Tire*, *Turbo Star*
- **Low-stress care**: hunger, mood, and energy decay gently while open and pause when closed — Cherry never dies.
- **Fullscreen auto-hide**: hides automatically when a fullscreen game or presentation is active.
- **English & Spanish UI**, switchable in Settings.
- **Local versioned JSON saves** with 30s autosave, save-on-quit, and two-step Reset Save.
- **Easy sprite overrides**: drop custom PNGs into `assets/sprites/` (e.g., `cherry_idle.png`, `cherry_walk_1.png`, `cherry_bow.png`).

## Controls
- **Left-drag** Cherry or a toy to pick up and toss.
- **Click or rub** Cherry to pet her.
- **Right-click** Cherry to open the context menu (`Feed`, `Toss Toy`, `Shop`, `Closet`, `Stats`, `Settings`, `Pause/Resume Tracking`, `Quit`).
- **System tray icon**: quick Show/Hide, Pause/Resume Tracking, and Quit.

## Requirements
- Windows 10/11
- [LÖVE 11.5](https://love2d.org/)

## Run From Source
```powershell
& "C:\Program Files\LOVE\love.exe" .
```

Optional flags (run with `lovec.exe` to view console output):
- `--test` — run headless simulation & data tests
- `--diag` — print overlay/monitor diagnostics and exit
- `--smoke` — run 5 live frames and exit
- `--dwm` — opt into experimental DWM blur-behind transparency instead of default color-key mode

## Building a Standalone Windows Pre-Release (`.exe`)
1. Package the project into `cherry.love` (zip `conf.lua`, `main.lua`, `src/`, and any `assets/`, excluding `.git`, `tests`, `*.log`, and `dist`).
2. Fuse with LÖVE 11.5:
   ```powershell
   cmd /c copy /b "C:\Program Files\LOVE\love.exe"+dist\cherry.love dist\Cherry.exe
   ```
3. Distribute `dist\Cherry.exe` alongside the required LÖVE runtime DLLs from `C:\Program Files\LOVE\` (`love.dll`, `lua51.dll`, `SDL2.dll`, `OpenAL32.dll`, `mpg123.dll`, `msvcp120.dll`, `msvcr120.dll`, `license.txt` — or simply whatever DLLs are present in `C:\Program Files\LOVE\`).

## Project Structure
```text
conf.lua                  # LÖVE 11.5 window/module config
main.lua                  # Bootstrap, event loop, autosave, crash logger
DESIGN.md                 # Architecture & v1 design spec
src/
  core/                   # Pure-Lua simulation, items, i18n (EN/ES), JSON, storage
  platform/               # Win32 LuaJIT FFI overlay & noop fallback
  render/                 # Procedural 48x48 Cherry sprites & renderer
  ui/                     # Cherry-themed context menu & floating panels
tests/
  test_simulation.lua     # Headless unit tests
```

## License
Released under the [MIT License](LICENSE). Replace `<Your Name or GitHub Username>` in `LICENSE` with your name before publishing.
