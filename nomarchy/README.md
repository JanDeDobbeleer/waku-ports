# nomarchy for waku

A port of the [Nomarchy 4](https://github.com/omacom/omarchy) ("Quattro") desktop shell to waku: the
top bar, the menu / app launcher, the theme and background switchers and the control panels. MIT,
derived from the upstream `shell/` directory (see `LICENSE`). The default theme is Catppuccin.

## Run it

    ..\start.ps1 -Port nomarchy       # live: your deployed engine, tray, app bar, Windows taskbar hidden
    ..\start.ps1 -Port nomarchy -Dev  # the shared bundled engine (..\bin), hidden, no tray, no app bar, taskbar left alone
    ..\stop.ps1                       # the engine restores the taskbar

| Hotkey | What |
|---|---|
| Alt+Shift+Space | The Nomarchy menu (also the Nomarchy icon in the bar) |
| Alt+Space | The app launcher (Apps list) |
| Ctrl+Alt+T | Theme switcher |
| Ctrl+Alt+B | Background switcher |
| Ctrl+Alt+E | Windows emoji picker (Win+.) |
| Ctrl+Alt+V | Windows clipboard history (Win+V) |

Needs the
**CaskaydiaMono Nerd Font** and **Material Symbols Rounded**. Install them for your user, without admin rights:

    .\tools\install-fonts.ps1

The port wrapper uses the shared `tools\install-fonts.ps1` at the repository root. No Python. The shell
uses its own home, `state\home`, not your user profile.

## What it does

| Part | How it works on Windows |
|---|---|
| Bar | menu, workspaces (Windows virtual desktops), layout switcher, running apps (one icon per program, with a thin line under the icon for taskbar progress), media (only while something plays), clock, weather, system monitor, tray, notification center, quick controls, Bluetooth, network, audio, power. Click the tray chevron for its flyout; right-click it to pin or hide icons |
| Layout switcher | the focused workspace's waku tiler layout, next to the workspaces, using the same icons as Celeste. Left-click for the next layout, right-click for the previous one; stays visible but dimmed when tiling is unavailable |
| Menu | Apps, Appearance (Theme, Background), Trigger (Emoji, Clipboard), Setup (Audio, Bluetooth, Network, Power, Windows Settings), About, System (Lock, Sleep, Sign out, Restart, Shut down) |
| Apps | the Start menu through the engine's `AppsService`: Win32, UWP and shortcuts, with icons. Search also finds open windows and calculates arithmetic; select a calculation to copy its result |
| Quick controls | a bar panel with a brightness slider, a Windows dark-mode toggle, a stay-awake toggle that keeps Windows from sleeping or turning off the display, and shortcuts to Windows' Project and Cast flyouts, airplane mode, Device Manager and Windows Settings |
| System monitor | a bar icon whose panel graphs the last two minutes of CPU and memory load, sampled every two seconds by the engine's `Cpu` and `Memory` services, and GPU load from `Gpu` while the panel is open (its counters are costly), with frequency, temperature, memory and VRAM use, and the drives' free space. Hover for current load; right-click opens Task Manager |
| Notification center | the bell next to the tray: the last 24 hours of notifications, Do Not Disturb (also on right-click), dismiss one or clear all |
| Media | the Windows media sessions (GSMTC) through the engine's `Mpris`. Click for cover art, a seek bar, previous/play/next, shuffle and repeat, and the source list; middle-click plays or pauses, the wheel skips |
| Theme switcher | Nomarchy themes (`themes\<name>\`, each with `colors.toml` and a generated `shell.toml`). Picking one saves its name and the shell reads that folder, so colours change live. Style > Wallpaper colors generates a theme from the current wallpaper (`tools\wallpaper-theme.ps1`) and updates it when the wallpaper or Windows light/dark mode changes |
| Background switcher | the images of the current wallpaper's folder (or `NOMARCHY_WALLPAPER_DIR`); a choice calls the engine's `Wallpapers.setWallpaper`, the service Celeste's port uses. It also sets the lock screen picture unless the service is told not to |
| Emoji, clipboard | Windows' own panels, opened by `tools\winkeys.ps1` (clipboard history must be on in Windows settings) |
| Wi-Fi | the engine's `Network` service behind `qs.compat.Networking`: scan, connect, disconnect, forget and radio switch. New personal networks accept a passphrase; hidden scan results accept an SSID. Enterprise sign-in opens Windows' Wi-Fi settings |
| Audio, Bluetooth, battery | the engine's Pipewire, Bluetooth and UPower modules; the audio panel ends with a link to the Windows volume mixer; the power panel's profiles are the Windows power modes (`PowerProfiles`) |

The power panel shows battery health and recent usage when the engine and battery provide them.
Active time is Windows' active-state time, not necessarily screen-on time. Changing the power mode
applies it to both battery and plugged-in operation.

Brightness controls use waku's selected Windows brightness source. They are unavailable when the
engine cannot control a display; per-monitor brightness is not supported. If you already have a
custom `state\home\.config\nomarchy\shell.json`, add `{"id":"nomarchy.controls"}` after the tray in its bar layout
to show Quick controls, and remove "nomarchy.idle" from disabledPlugins (with idle.screensaver and idle.lock
set to 0) for its stay-awake toggle. User configuration replaces the default rather than merging with it.
Add `{"id":"nomarchy.layout-switcher"}` after `nomarchy.workspaces` in a custom bar layout to show
the layout switcher.

The Apps list starts with favorites for the default browser (a blank page), File Explorer and Windows
Terminal. To change their order or hide them, create
`state\home\.config\nomarchy\launcher-favorites.json` with an array such as
`["terminal", "browser"]`. An empty array hides the section. Windows Terminal is disabled when
`wt.exe` is not on the PATH.

Left-click a workspace number to switch to it, or the spare number to create a desktop. Right-click
an existing desktop's indicator to remove that desktop, as in Celeste.

Dropped (they run `nomarchy-*`, `hyprctl`, `timedatectl` or other Linux commands): the indicators, world
clock, system-update, keyboard-layout, agents, monitor, Tailscale, Dropbox, Wi-Fi QR, speed-test, the
Linux emoji/clipboard/reminders overlays, the low-battery warning (Windows shows its own), night light,
remote session, lock screen, polkit prompt
and the Unix-socket IPC. Switched off by default: the background layer (Windows or another shell draws the
wallpaper) and the dock.

## Developing

| Tool | What it does |
|---|---|
| `..\tools\check.ps1 -Port nomarchy` | Lints, compiles every QML file, boots the shell and checks its performance budget (see the root README) |
| `tools\run.ps1 -Seconds 12` | Boots the shell, reports status and log problems, then quits. `-Call 'shell call nomarchy.menu open {"menu":"apps"}'` runs `wakuc call` lines |
| `tools\menu-state.ps1 -Menu apps -Rows 8` | Opens a menu and prints its state and rows, no screenshot |
| `tools\winshot.ps1` | Saves each shell window as a PNG (transparency is lost; desktop captures can contain private content) |
| `tools\gen-themes.ps1` | Regenerates `themes\<name>\shell.toml` and `themes\ThemeList.js` after a change to a theme's colors or to `default\themed\shell.toml.tpl`; commit the result |
| `tools\build-menu.py` | Regenerates the Windows menu from the upstream one |

`Menu.qml` and `ImagePicker.qml` have `debugState` helpers (marked `PORTDBG`) that the tools above call.

## Port notes (the non-obvious ones)

- The shell runs no bash and needs no environment: it reads its folder from `Quickshell.shellDir` and
  keeps its state in `state\home` (`Commons.Paths`). Menu and bar commands run through `cmd.exe /c`;
  longer jobs are PowerShell scripts in `tools\`.
- Paths handed to Qt need `file:///D:/...` (`Util.fileUrl`).
- The engine's `PopupAnchor` has `item`, `rect`, `edges`, `gravity` only; popups follow `anchor.item`.
- `OverlayWindow` waited for a Hyprland monitor; it now builds one from the screen.
- `IpcHandler` is the engine's own (`import waku as W`); `wakuc call <target> <function>` reaches it.
- `Quickshell.Networking` has only `wifiEnabled`; `qs.compat` supplies the rest.
- `theme.name` holds the theme's folder name (`tokyo-night`); the picker matches rows against it.

## Known gaps

- Not verified on screen: the look of the bar, menu and both switchers; applying a background (only a
  call with the current wallpaper was tried); Win+. / Win+V from the hotkeys; Wi-Fi with a real adapter.
- Wi-Fi: hidden networks can be entered when the adapter reports a hidden scan result. Enterprise
  setup and other hidden networks use the Windows Wi-Fi settings button. Constrained connectivity
  can indicate a captive portal, but Windows'
  connectivity level is only a hint and may also indicate a proxy or other restriction.
- The audio input meter is empty (`PwNodePeakMonitor` is a stub). The weather widget needs `curl` and
  network access (wttr.in).
- The tooltip logs "Binding loop detected for property contentWidth" (engine `PopupWindow`).
- `PopupCard` and the tooltip no longer clamp to the screen edge.
- The theme list has no per-theme wallpapers (those are large and live in Nomarchy's repo).

## Keys and tiling

This port uses waku's own tiler and key handler. No komorebi, whkd or AutoHotkey is needed. The shell
turns the tiler on (`Tiling.enabled`, in `shell.qml`) and ships its bindings in `keys.conf` next to
`shell.qml`; `wakukeys` reads that file by itself when it runs with this folder as `--config-home`
(`start.ps1` and `wakuc startup enable` both do). All three ports ship the same file, so they behave the
same. Edit `keys.conf` and save: the daemon reloads it. `wakukeys status` shows what is bound.

Windows reserves `Alt+Space` and `Win+L`; they cannot be bound.

| Keys | Does |
|---|---|
| `Alt+T` | new Windows Terminal window |
| `Alt+Q` | close the focused window |
| `Alt+M` | minimize the focused window |
| `Alt+Shift+O` | reload the shell |
| **Focus** | |
| `Alt+Left/Down/Up/Right` | focus the window in that direction |
| `Alt+Shift+[` / `Alt+Shift+]` | focus the previous / next window |
| **Move** | |
| `Alt+Shift+Left/Down/Up/Right` | swap the window with its neighbour |
| `Alt+Shift+Enter` | promote the window to the main slot |
| **Stacks** (windows that share one slot; the top one shows) | |
| `Ctrl+Alt+Shift+Left/Down/Up/Right` | stack the window onto its neighbour |
| `Alt+;` | take the window out of its stack |
| `Alt+[` / `Alt+]` | cycle the stack backward / forward |
| **Resize** | |
| `Alt+=` / `Alt+-` | wider / narrower |
| `Alt+Shift+=` / `Alt+Shift+-` | taller / shorter |
| **Layout** | |
| `Alt+L` | next layout: mainStack, mainStackTop, columns, rows, bsp, grid, centerMain |
| `Alt+X` / `Alt+Y` | mirror the layout horizontally / vertically |
| `Alt+F` | float the window, or tile it again |
| `Alt+Shift+M` | monocle: the focused window fills the area |
| `Alt+Shift+R` | retile every window of the desktop |
| `Alt+P` | pause or resume the tiler |
| **Desktops** | |
| `Alt+1` ... `Alt+9` | go to desktop 1 to 9 |
| `Alt+Shift+1` ... `Alt+Shift+9` | move the window to desktop 1 to 9 (you stay); past the last desktop it makes one new desktop |
| `Ctrl+Alt+Left` / `Ctrl+Alt+Right` | previous / next desktop |

The same actions run from a terminal: `wakuc tile layout next`, `wakuc tile focus left`,
`wakuc desktop goto 2`, `wakuc tile status`.
