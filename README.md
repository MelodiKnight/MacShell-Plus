<h1 align="center">MacShell Plus</h1>

<p align="center">
  <b>Everything in <a href="https://github.com/0-ss/MacShell">MacShell</a> 0.5.3, plus a workspace overview, live icon themes,<br>
  online wallpapers, full file handling on the desktop and more.</b><br>
  <sub>An independent fork of MacShell by <a href="https://github.com/0-ss">Rickky</a>. Not the official project.</sub>
</p>

<p align="center">
  <img width="128" height="128" alt="MacShell Plus logo: a banana" src="MacShell/assets/macshell-plus-logo.svg" />
</p>

<p align="center">
  <img width="100%" alt="The workspace overview: ten desktops with their windows, and a search field" src="screenshots/overview.webp" />
  <br>
  <sub>The workspace overview</sub>
</p>

<p align="center">
  <a href="#quick-start">Quick start</a> ·
  <a href="#what-plus-adds">What Plus adds</a> ·
  <a href="#screenshots">Screenshots</a> ·
  <a href="#requirements">Requirements</a> ·
  <a href="#install">Install</a> ·
  <a href="#updating">Updating</a> ·
  <a href="#hyprland-configuration-lua">Hyprland config</a> ·
  <a href="#maclock">MacLock</a> ·
  <a href="#troubleshooting">Troubleshooting</a>
</p>

---

## Quick start

You need Hyprland 0.55+ with a Lua config (`hyprland.lua`). On Arch and Fedora, the installer offers to install
everything else.

```sh
git clone https://github.com/MelodiKnight/MacShell-Plus
cd MacShell-Plus
bash install.sh
```

Choose **6** for the graphical installer, then log out and back in. Your settings are kept, and any previous MacShell is
backed up first. More detail: [full install guide](#install), [fresh Arch install](#fresh-arch-install-recommended-route).

> **Plus replaces MacShell.** It keeps the original's folder and command names (`~/.config/quickshell/MacShell`,
> `qs -c MacShell`, `macshell-install`), so your settings and keybinds still work. You can't have both installed at once.
>
> **Found a bug in Plus?** Please [report it here](https://github.com/MelodiKnight/MacShell-Plus/issues), not to the
> original project.

## About

A macOS Tahoe–style **menu bar + Dock** for Hyprland, built on [Quickshell](https://quickshell.org), with a real-time
"Liquid Glass" refraction shader, window previews, Spotlight, clipboard/emoji picker, notifications, Control Center,
screenshots, screen recording, desktop widgets (weather, calendar, clock, music player), a wallpaper picker, an
Alt+Tab switcher and a full lock screen, all in one Quickshell process.

The repository also ships **MacLock**, a matching Liquid Glass lock screen. It is a separate Quickshell config on
purpose: it runs as its own process, so a shell crash can never take the lock with it.

Best icon pack for the shell: https://github.com/Scrimas/MacOS-Like

> **Heads up:** this targets **Hyprland 0.55+ with a Lua config** (`hyprland.lua`) and a recent **Quickshell (0.3.x)**.
> See [Requirements](#requirements) and [Known issues](#known-issues).

## What Plus adds

| | Feature | Where |
|---|---|---|
| **Workspaces** | Overview of every workspace with its windows, on the display you are using: drag windows between workspaces, click to jump, start typing to search | Tap `Super`, or `Super+Tab` |
| **Desktop files** | Rename in place, copy / cut / paste, keyboard shortcuts (`F2`, `Delete`, `Enter`, `Space`, `Ctrl+A`), drag and drop to and from other apps, paste a copied picture as a file | The desktop |
| **Icons & pointer** | Switch icon and pointer themes without restarting, for MacShell, GTK and KDE apps together. Build your own mix from Papirus and WhiteSur | Settings → Icons & Cursor |
| **Online wallpapers** | Search Wallhaven, Unsplash, Pexels and two open collections, with filters; download or apply in one click. Move local wallpapers to the Trash | Wallpaper picker → Online |
| **Battery** | Low battery warnings at 20, 10 and 5 %, and a Battery Saver switch | Popup, Control Center, Settings → Battery |
| **Second screen** | Duplicate your screen or extend the desktop onto the second one | `Ctrl+Super+P`, Control Center |
| **iPhone & AirPods** | Battery of your iPhone, each AirPod and the case; AirPods listening mode; where the iPhone's audio plays. Needs [Tether](https://github.com/zackb/tether): Settings checks your setup and can install and set it up for you. Off until you turn it on; hides the Tether app's own tray icon | Settings → iPhone & AirPods, menu bar, Control Center, desktop widget |
| **BananaDrop** | AirDrop-style sharing with nearby devices: send and receive files with any phone or computer running the free [LocalSend](https://localsend.org) app (iPhone, Android, Mac, Windows, Linux). Always asks before receiving; receive from no one, contacts or everyone. Off until you turn it on | Settings → BananaDrop, menu bar |
| **Control Center box** | Optional blurred glass box around the whole Control Center, from invisible to frosted, with a live preview while you drag | Settings → Control Center |
| **System updates** | Pending update count in the menu bar; click to install (Arch) | Menu bar |
| **Weather** | Optional precise location from nearby Wi-Fi networks, see [Privacy](#privacy) | Settings → Widgets |
| **Notifications** | Clicking one opens the app that sent it; clear a single one from its popup or the lock screen | Notifications, MacLock |
| **Lock screen** | Optional [face unlock](#face-unlock-optional) | MacLock |

**Online wallpapers:** search five sources from the wallpaper picker.

<p align="center">
  <img width="100%" alt="The wallpaper picker's Online tab with Wallhaven results" src="screenshots/online-wallpapers.webp" />
</p>

**Icons & Cursor:** switch themes live, or build your own mix.

<p align="center">
  <img width="100%" alt="Settings, Icons & Cursor: installed icon themes and the custom icon pack" src="screenshots/icons-and-cursor.webp" />
</p>

**Low battery warning,** with Battery Saver one click away.

<p align="center">
  <img width="700" alt="Low battery popup at 10 percent" src="screenshots/low-battery.webp" />
</p>

### Keys that Plus adds

| Keys | Action |
|---|---|
| `Super` (tap), `Super+Tab` | Workspace overview |
| `Super+Esc` | System Settings |
| `Super+A` / `Super+N` / `Super+Shift+N` | Control Center / Notification Center / clear notifications |
| `Super+K` / `Super+G` | Clock / Game Mode |
| `Super+Shift+E` | Edit desktop widgets |
| `Ctrl+Super+T` | Wallpaper picker |
| `Super+Shift+S` / `Super+Shift+W` / `Shift+Print` | Screenshot: region / window / screen |
| `Alt+Shift+Tab` | Previous app in the switcher |
| `Ctrl+Super+P` | Second screen: duplicate / extend |
| `Ctrl+Super+Shift+D` | Light / dark |
| `Ctrl+Super+R` | Restart the shell |

These **replace** earlier binds on the same keys. They live in `~/.config/hypr/macshell.lua`, which the installer rewrites
on every update, so put your own binds in `hyprland.lua` after `require("macshell")`. That file also sets
`misc.focus_on_activate`, so a link clicked in one app brings the browser forward.

### Optional packages

`pacman-contrib` (update count), `fd` (faster file search), `librsvg` and `python-pyqt6` (repairs app icons Qt draws
wrongly), `papirus-icon-theme` and WhiteSur (the custom icon mix). Unsplash and Pexels need a free API key of your own.

### Privacy

With the weather widget on automatic location, the IDs and signal strengths of nearby Wi-Fi networks (never their names)
are sent to [BeaconDB](https://beacondb.net), or to Google if you add your own Geolocation API key. The resulting
position, rounded to about 100 m, goes to OpenStreetMap to find the place name. If that fails, your IP address is used,
as in the original MacShell. Set a city in Settings → Widgets to avoid all of this.

### Coming from the original MacShell

Run this repository's `install.sh`. Your settings are kept and the previous install is backed up. Updates then come from
this repository.

## Screenshots

These pictures are from the original MacShell. For the new features, see [What Plus adds](#what-plus-adds).

### MacShell

<p align="center">
  <img width="854" alt="MacShell quick showcase" src="https://github.com/user-attachments/assets/b75da31c-73a3-4830-af70-2e0b74f85bf0" />
</p>

**The whole desktop:** widgets, the menu bar on top and the Dock at the bottom.

<p align="center">
  <img width="100%" alt="MacShell desktop: widgets, the menu bar on top and the Dock at the bottom" src="https://github.com/user-attachments/assets/600f75bc-b4d1-442d-bec5-41ee7dfa5023" />
</p>

<p align="center">
  <img width="486" height="674" alt="image" src="https://github.com/user-attachments/assets/95f97669-3d3e-4859-965d-affcb1499f6a" />

</p>

**The Dock,** with Liquid Glass.

<p align="center">
  <img width="100%" alt="The MacShell Dock with Liquid Glass" src="https://github.com/user-attachments/assets/edf45f8f-b71a-4bc5-9880-46dafbebf47c" />
</p>

**Control Center (New)**

<p align="center">
  <img width="313" height="510" alt="image" src="https://github.com/user-attachments/assets/cb6c5708-5786-4328-89bd-24737d39e482" />
</p>

### MacLock

<table align="center">
  <tr>
    <td align="center" width="50%">
      <img width="100%" alt="MacLock lock screen" src="https://github.com/user-attachments/assets/6ef28e50-612f-4e7b-9822-c0aa0168a6ae" />
      <br>
      <sub>Lock screen</sub>
    </td>
    <td align="center" width="50%">
      <img width="100%" alt="MacLock lock screen with the media player" src="https://github.com/user-attachments/assets/0d15dc6f-8def-47dc-8e42-fa2959e7e5eb" />
      <br>
      <sub>Lock screen media player</sub>
    </td>
  </tr>
</table>

## Files

```
MacShell-Plus/          (this repository)
├── install.sh          installer / updater
├── README.md
├── tools/              helper commands  ->  ~/.local/bin
├── MacShell/           the shell      ->  ~/.config/quickshell/MacShell
└── MacLock/            the lock screen ->  ~/.config/quickshell/MacLock
```

The two are installed as **separate** Quickshell configs (neither lives inside the other).

**MacShell**

| File | Purpose |
|---|---|
| `shell.qml` | Entry point. Shared hub: window geometry, wallpaper lookup, capture gating. |
| `MacBar.qml` | Menu bar, Control Center, Spotlight, notifications, switcher, screenshots, wallpaper picker. |
| `MacDock.qml` | Dock, window previews, and the Settings window. |
| `MacOverview.qml` | **Plus:** the workspace overview. |
| `MacBattery.qml` | **Plus:** the low battery popup. |
| `MacScreens.qml` | **Plus:** the second screen picker (duplicate / extend). |
| `MacTether.qml` | **Plus:** iPhone & AirPods state from Tether, used by the menu bar, Control Center, the widget and Settings. |
| `MacBananaDrop.qml`, `BDPill.qml` | **Plus:** BananaDrop state and actions (hub.bananadrop), and a button of its menu bar popover. |
| `DevicesWidget.qml`, `TBattery.qml` | **Plus:** the iPhone & AirPods desktop widget, and the battery level in its popover. |
| `Icons.qml` | **Plus:** icon lookup that can switch themes without a restart. |
| `wifi-locate.py` | **Plus:** weather location from nearby Wi-Fi networks. |
| `Desktop.qml`, `DesktopIcon.qml` | Desktop icons. Plus adds renaming, copy / paste and drag and drop. |
| `macshell.lua` | Autostart and keybinds, installed to `~/.config/hypr/`. |
| `ClockApp.qml` | The Clock app window (opened from the menu bar clock). |
| `MacWidgets.qml` | Desktop widgets layer (data, placement, editing). |
| `WidgetVisual.qml` | Draws one widget; shared by the desktop layer and the Liquid Glass backdrop, so menus refract the widgets too. |
| `WeatherWidget.qml`, `WeatherIcon.qml`, `WeatherHourCol.qml`, `CalendarWidget.qml`, `ClockWidget.qml`, `PlayerWidget.qml`, `PlayerArt.qml`, `PlayerBtn.qml`, `PlayerGlyph.qml`, `ImageWidget.qml`, `MarqueeText.qml` | The widgets and their helpers (`ImageWidget.qml` shows a picture of your choice). |
| `SPopUp.qml`, `Dissolve.qml`, `MorphText.qml`, `MorphGlyph.qml`, `WGlyph.qml`, `ClockGlyph.qml`, `Wheel.qml` | Shared UI pieces and effects. |
| `liquidglass.frag` (+ `contourglow`, `tintcard`, `dust`, `burn`, `fade`) | Shaders. Prebuilt `.frag.qsb` files ship next to them; `liquidglass.frag` is recompiled with `qsb` on first run. |
| `EmojiData.js` | Emoji fallback data for Spotlight (from [gemoji](https://github.com/github/gemoji), MIT). |
| `macshell-update` | Update tool (installed to `~/.local/bin`, see [Updating](#updating)). The installer also writes `macshell-start`, the script the Hyprland autostart runs. |
| `banana-mark-black.svg`, `banana-mark-white.svg` | The banana for the menu bar, chosen in Settings → Menu Bar logo. Settings also offers the Arch logo or an image of your own. |
| `assets/` | Icons and the credits pictures. |

**MacLock**

| File | Purpose |
|---|---|
| `shell.qml` | Entry point: session lock, IPC (`lockscreen`), preview mode. |
| `LockScreen.qml` | The lock screen UI and PAM password check. |
| `Backdrop.qml` | **Plus:** the wallpaper layer used with face unlock. |
| `lock-via-ipc.sh` | Helper for your keybind: starts MacLock if needed, then locks. |
| `Glass.qml`, `Glyph.qml`, `MorphGlyph.qml`, `MorphText.qml`, `ClockGlyph.qml`, `ContourGlow.qml` and the `*.frag` / `*.qsb` shaders | Visuals. |
| `hyprland.lua` | Snippet with the keybind (copy it into your config). |

**tools** (all from Plus)

| File | Purpose |
|---|---|
| `macshell-theme` | Applies icon and pointer themes, and builds the custom icon mix. |
| `macshell-wallsearch` | Searches and downloads online wallpapers. |
| `macshell-desk-paste` | Copies and moves files for the desktop. |
| `macshell-sysupdate` | Counts and installs system updates. |
| `macshell-tether` | Reads the iPhone & AirPods state from the Tether daemon; checks and runs the Tether setup. |
| `macshell-bananadrop` | BananaDrop: finds LocalSend devices, sends and receives files (LocalSend protocol v2.1, port 53317). |
| `macshell-restart`, `macshell-darkmode-toggle` | Restart the shell; switch light / dark. |

and more.

## Requirements

### Required

| What | Why |
|---|---|
| **Hyprland ≥ 0.55, running a Lua config** (`~/.config/hypr/hyprland.lua`) | Window actions, the Alt+Tab focus, "paste after picking", Log Out and the floating Settings window use Lua dispatches (`hyprctl dispatch 'hl.dsp…'`, `hyprctl eval`). On older versions or a `.conf` session these actions fail; the bar, Dock, glass and previews still work. Quick test: `hyprctl dispatch 'hl.dsp.no_op()'` must not error. |
| **Quickshell ≥ 0.3.0** (0.3.2 recommended) | Needs the Hyprland module (`HyprlandToplevel`, `lastIpcObject`, Lua-config support), `ScreencopyView`, `IpcHandler`, and the UPower / Pipewire / Mpris / SystemTray / Notifications services. |
| Quickshell built with **Wayland**, **Hyprland**, **Screencopy → Hyprland Toplevel Export**, **Pipewire**, **UPower**, **Mpris**, **System Tray** | Distro packages normally enable all of these. Check the build info that `qs` prints in its logs. |
| **Qt 6.5+** with `qt6-declarative`, `qt6-wayland`, **`qt6-shadertools`** (provides `qsb`) | `QtQuick.Effects` (MultiEffect) needs 6.5+. `qsb` compiles `liquidglass.frag` on first run. Without it (and without a prebuilt `liquidglass.frag.qsb`) the glass falls back to "Normal Blur". |
| `qt6-svg` (recommended) | SVG app icons. |
| `hyprctl`, `sh`, `xdg-open` | Core. |
| An **icon theme** (Papirus, Adwaita, …) set for Qt apps | App icons in the Dock and Spotlight come from the system theme. If icons are blank, set one with `qt6ct` or `QS_ICON_THEME`. |
| `curl`, `tar` | Used by the installer and the updater, and by the Weather widget. |
| Font **Inter** (default) | Falls back to the system font; "Noto Sans" / "System" can be chosen in Settings. |

### MacLock (only if you use the lock screen)

| What | Why |
|---|---|
| A PAM stack at `/etc/pam.d/hyprlock` (installed by the `hyprlock` package) | MacLock checks passwords with it. The installer warns if the file is missing. |
| Quickshell with the **Pam** and **session-lock** modules | Distro packages normally include them. |
| Hyprland `misc:allow_session_lock_restore` (recommended) | Lets a restarted MacLock take over a lock if it ever dies. |

### Optional (missing tools just disable that feature)

| Feature | Tool(s) |
|---|---|
| Screenshots (Print key) | `grim`, `wl-clipboard` (clipboard copy), `libnotify` (`notify-send`) |
| Clipboard history + Emoji (Spotlight) | `wl-clipboard`, `cliphist` (the shell starts the `wl-paste --watch cliphist store` watchers itself) |
| Screen recording | `wf-recorder` |
| BananaDrop | `python`, `openssl`, `zenity` or `kdialog` (file picker); with a firewall, allow port 53317 (`sudo ufw allow 53317`) |
| iPhone & AirPods | [`tether`](https://github.com/zackb/tether) (AUR `tether-bin`), `python` |
| Color picker | `hyprpicker` |
| Night Shift | `hyprsunset` |
| Brightness | `brightnessctl` |
| Wi-Fi / VPN / Ethernet | NetworkManager (`nmcli`); fallback editor `nm-connection-editor` or `nmtui` |
| Bluetooth | `bluez` (`bluetoothctl`) **and the `bluetooth` service running** (`sudo systemctl enable --now bluetooth`; the installer offers to do this), `rfkill` (util-linux) to un-block the adapter |
| Audio device routing | `wpctl` (WirePlumber) or `pactl` |
| Privacy indicators | PipeWire (`pw-dump`) |
| Keep Awake | `systemd-inhibit` |
| Lock / Sleep / Restart / Shut Down | `loginctl`, `systemctl` (UWSM sessions are stopped via `uwsm`) |
| Trash watching / emptying | `inotify-tools` (`inotifywait`), `ktrash6`/`ktrash5`, or a file manager (`dolphin`, `nautilus`, `thunar`, `nemo`, `pcmanfm-qt`) |
| Folder pickers in Settings, picking a picture for an Image widget | `zenity`, `kdialog` or `yad` |
| "About This Linux" | `fastfetch` or `neofetch` |
| Do Not Disturb (Focus) | `dunstctl`, `makoctl` or `swaync-client` (only if you keep one of those) |
| Emoji search keywords | `emoji-test.txt` from the `unicode-emoji` package (otherwise `EmojiData.js` is used) |
| Setting the wallpaper | `awww` (recommended; its daemon is started for you). Fallbacks: `swww`, Noctalia, `hyprpaper`, `swaybg` — or set a command yourself (see [Wallpaper](#wallpaper)) |
| Animated (video) wallpapers | `mpvpaper`, `ffmpeg` (thumbnails and previews) |
| Installer extras | `rsync` (faster file sync), `systemd` (daily automatic updates) |
| Default apps | terminal `kitty`, file opener `xdg-open` — change `terminal`, `launcher`, `filesCmd`, `clipboardCmd` in `~/.config/macbar/settings.json` |

### Conflicts

This shell **replaces** your bar, dock and notification daemon. Stop anything that overlaps:

- Other bars/shells (waybar, hyprpanel, ags, Noctalia, Caelestia, …) and docks (nwg-dock, …).
- Notification daemons (`dunst`, `mako`, `swaync`): the bar owns `org.freedesktop.Notifications`.
  `systemctl --user disable --now dunst` (or `mako` / `swaync`).

## Install

1. Install the requirements above. On Arch, for example:
   ```sh
    sudo pacman -Syu

    sudo pacman -S --needed \
      hyprland quickshell hyprlock awww \
      qt6-base qt6-declarative qt6-wayland qt6-shadertools qt6-svg \
      grim slurp wl-clipboard wf-recorder cliphist \
      libnotify brightnessctl \
      networkmanager bluez bluez-utils \
      inotify-tools \
      inter-font noto-fonts noto-fonts-emoji \
      xdg-desktop-portal-hyprland \
      xdg-utils polkit \
      pipewire wireplumber pipewire-pulse \
      kitty
   ```
   Other distros: install the equivalents. Fedora has a Quickshell COPR; Nix has `pkgs.quickshell`.
   You can skip this: the installer checks every requirement (tools, Qt libraries, fonts, icon theme, portals,
   `hyprlock`, the optional helpers such as `awww`, `zenity`, `slurp`, `ffmpeg`) and installs the missing ones for you
   with pacman, dnf or apt, after asking once (`-y` skips the question). Packages that are not in the main
   repositories, such as `quickshell` or `awww`, come from the AUR (`yay` / `paru`; on Arch the installer can build
   `yay` for you) or the Fedora COPR. It also enables the `bluetooth` service, which Bluetooth needs.
   `bash install.sh --deps-only` does just this step.
   Hyprland 0.55+ with a Lua config may need a newer package than your distro ships, so check `hyprctl version`.
   Debian/Ubuntu have no `quickshell` / `hyprland` packages: build those from source.
2. Run the installer from a clone:
   ```sh
   git clone https://github.com/MelodiKnight/MacShell-Plus
   cd MacShell-Plus
   bash install.sh
   ```
   Then choose 6 for the graphical installer (recommended).

   The installer creates `~/.config/hypr/macshell.lua` with the keybinds and autostart, so you don't need to bind anything by hand.

   It installs **MacShell** to `~/.config/quickshell/MacShell` and **MacLock** to `~/.config/quickshell/MacLock`,
   and loads `macshell.lua` from your `hyprland.lua` (Hyprland 0.55+). With only a classic `hyprland.conf`, it adds just the
   autostart line there. The block runs `~/.local/bin/macshell-start`, which waits for
   the compositor, never starts a second copy and restarts the shell if it crashes. Remove the block between the
   `MacShell (added by install.sh)` markers to undo it. Your settings are never touched, and the previous
   install is backed up first (last 3 kept in `~/.local/share/macshell/backups/`).

   When run from a clone, the installer first checks GitHub: if the repository has a newer version (and your clone has
   no uncommitted changes) it downloads and installs that one automatically.

   Don't reach the install folders through a symlink; Quickshell ≥ 0.3 derives its state folders from the link path.
3. Try it:
   ```sh
   qs -c MacShell
   ```
   On first run with the Liquid Glass style, `liquidglass.frag` is compiled with `qsb` and cached in
   `~/.config/macdock/liquidglass.frag.qsb`. Watch for `[macbar-glass] state: ready` in the log.
4. Used `--no-autostart`? Then add the Hyprland config below yourself.

### Installer options

| Option | Effect |
|---|---|
| `-y`, `--yes` | Don't ask questions (answer yes). |
| `--no-deps` | Skip the dependency check and package installation. |
| `--deps-only` | Only check / install dependencies (and enable the services below), then stop. |
| `--doctor` | Check the whole setup (environment, services, wallpaper, shaders, Hyprland, GPU) and explain each problem. |
| `--low-power` | Settings for older computers: no live window capture, no magnification, plain blur, no real-time glass. |
| `--no-services` | Don't enable system services (bluetooth, NetworkManager, power-profiles-daemon, PipeWire). |
| `--no-autostart` | Don't touch the Hyprland config. |
| `--no-rules` | Don't add the Liquid Glass layer rules to the Hyprland config. |
| `--channel release\|main` | `release` (default): latest release, or the newest commit if there are none. `main`: always the newest commit. |
| `--no-lock` | Install MacShell only, without MacLock. |
| `--check` | Only check for a newer version (exit 0 = up to date, 10 = update available). |
| `--local` | Install the local clone as it is, don't look for a newer version on GitHub. |
| `--auto-update` / `--no-auto-update` | Set up / remove a daily systemd user timer that installs updates by itself. |
| `--ref REF` | Install a specific tag or commit. |
| `--from-dir DIR` | Install from a local folder instead of downloading. |
| `--uninstall` | Remove MacShell and MacLock (settings are kept). |

Environment: `MACSHELL_REPO`, `MACSHELL_BRANCH`, `MACSHELL_CHANNEL`, `MACSHELL_DEST`, `MACLOCK_DEST`, `GITHUB_TOKEN`.

## Updating

Run `macshell-install` and choose **Install shell**. It downloads the newest version from this repository.

Or update your clone and run the installer from there:

```sh
cd MacShell-Plus
git pull
bash install.sh
```

The menu:

```
MacShell (installed: x.x.x)

  1) Install shell
  2) Check for updates
  3) Uninstall shell
  4) Bind help
  5) Check this setup (doctor)
  6) Graphical installer
  7) Login screen (set up / remove)
  q) Quit
```

- **Install shell** installs MacShell and MacLock (or reinstalls them).
- **Check for updates** compares your version with GitHub and, if there is a newer one, asks whether to install it (y/n).
- **Uninstall shell** removes MacShell and MacLock (your settings are kept).
- **Bind help** opens the Hyprland keybind section of this README in your browser.
- **Check this setup** checks your current setup, looks for problems and explains how to fix them.
- **Graphical Installer** opens the graphical installer (recommended).
- **Login screen** sets up MacLock's look as your login screen, or removes it again.

The other tools are still available as options: `--doctor`, `--low-power`, `--deps-only` (see `--help`).

## Hyprland configuration (Lua)

The installer sets all of this up for you. By hand, the simplest way is to copy
[`MacShell/macshell.lua`](MacShell/macshell.lua) to `~/.config/hypr/`, add `require("macshell")` to your `hyprland.lua`, and
add the four layer rules below. That file has every keybind, including [the ones Plus adds](#keys-that-plus-adds).

This is the minimum, with only the original MacShell's main keys:

```lua
-- autostart (remove other bars / docks / notification daemons first).
-- install.sh adds this for you; macshell-start waits for the compositor and restarts the shell if it crashes.
hl.on("hyprland.start", function()
    hl.exec_cmd("sh ~/.local/bin/macshell-start")
end)

-- layer rules: blur for the glass surfaces
hl.layer_rule({ name = "macdock",  match = { namespace = "macdock"  }, blur = true, ignore_alpha = 0.2,  no_anim = true })
hl.layer_rule({ name = "macspot",  match = { namespace = "macspot"  }, blur = true, ignore_alpha = 0.05, no_anim = true })
hl.layer_rule({ name = "macbarbg", match = { namespace = "macbarbg" }, blur = true, ignore_alpha = 0.05, no_anim = true })
hl.layer_rule({ name = "macshot",  match = { namespace = "macshot"  }, no_anim = true })   -- optional: no fade on the screenshot picker

-- The Settings window floats and centres itself when it opens, so it needs no window rule.

-- keybinds (the name after -c is the config folder name, case-sensitive)
local qs = "qs -c MacShell ipc call "

hl.bind("SUPER + V",          hl.dsp.exec_cmd(qs .. "spotlight clipboard"))
hl.bind("SUPER + period",     hl.dsp.exec_cmd(qs .. "spotlight emoji"))
hl.bind("SUPER + Space",      hl.dsp.exec_cmd(qs .. "spotlight toggle"))
hl.bind("ALT + TAB",          hl.dsp.exec_cmd(qs .. "switcher next"))
hl.bind("CTRL + ALT + W",     hl.dsp.exec_cmd(qs .. "wallpapers toggle"))
hl.bind("PRINT",              hl.dsp.exec_cmd(qs .. "screenshot region"))

-- MacLock (lock screen)
hl.bind("SUPER + L",          hl.dsp.exec_cmd("sh ~/.config/quickshell/MacLock/lock-via-ipc.sh"))
```

Change `SUPER + L` if that key is already used. On a classic `hyprland.conf` the same bind is
`bind = SUPER, L, exec, sh ~/.config/quickshell/MacLock/lock-via-ipc.sh`.

Also make sure **blur is enabled** in your Hyprland `decoration` settings, or the "Normal Blur" style won't blur.

### IPC reference

`qs -c MacShell ipc call <target> <function>`

| Target | Functions |
|---|---|
| `spotlight` | `toggle`, `clipboard`, `emoji`, `apps` |
| `screenshot` | `region`, `screen`, `window` |
| `wallpapers` | `toggle`, `open`, `close`, `online`, `filters` |
| `switcher` | `next`, `prev`, `commit`, `cancel` |
| `overview` | `toggle`, `open`, `close`, `go N` (workspace N) |
| `battery` | `status`, `saver true\|false`, `test PERCENT` (show the popup), `close` |
| `sysupdates` | `refresh`, `run` |
| `tether` | `status`, `check`, `setup` (opens the setup in a terminal), `mode off\|anc\|transparency\|adaptive`, `audio here\|phone\|auto`, `enable true\|false` |
| `screens` | `toggle`, `close`, `duplicate`, `extend`, `status` |
| `bananadrop` | `status`, `scan`, `mode off\|contacts\|everyone`, `send DEVICE PATH`, `accept`, `decline`, `enable true\|false` |
| `settings` | `toggle`, `open` (works even if both the bar and the Dock are disabled) |
| `widgets` | `toggle` (edit mode), `refresh` (re-fetch the weather), `edit true\|false` (move / remove desktop widgets) |
| `glass` | `captures true\|false` (window previews on/off, same as Settings → Dock Behavior → *Live window capture*) |

## MacLock

A macOS-style lock screen using the same Liquid Glass look (see the [screenshots](#maclock-1) above). Each lock runs in
its own process (a Wayland session lock is used once), and `lock-via-ipc.sh` starts a fresh one for every lock, so the
keybind above is all you need.

```sh
sh ~/.config/quickshell/MacLock/lock-via-ipc.sh        # lock now (what the keybind runs)
qs -c MacLock ipc call lockscreen lock                 # same, if an IPC-ready MacLock is already running
qs -c MacLock                                          # lock immediately, one-shot (e.g. from hypridle)
MACLOCK_PREVIEW=1 qs -c MacLock                        # preview the design as a window, no real lock
```

Passwords are checked with PAM (`/etc/pam.d/hyprlock`). To lock on idle or before sleep with `hypridle`, set
`lock_cmd = sh ~/.config/quickshell/MacLock/lock-via-ipc.sh`.

### Face unlock (optional)

Off unless you set it up; without it MacLock works exactly as described above. It needs a PAM face module such as
`pam_face_unlock` or `pam_howdy`, and two files:

```
# /etc/pam.d/quickshell            (used when you press Enter on an empty password field)
-auth  sufficient  /usr/lib/security/pam_face_unlock.so
auth   include     system-auth

# /etc/pam.d/quickshell-password   (used when you type a password; optional, /etc/pam.d/hyprlock otherwise)
auth   include     system-auth
```

`system-auth` is the Arch and Fedora name; Debian and Ubuntu call it `common-auth`. To see face-unlock's own bubble above
the lock screen, set `misc.session_lock_xray = true` in Hyprland. Keep a second TTY logged in while you test PAM changes.

## Dock icon tint

Settings → Desktop & Dock → Icon Tint re-colours every Dock icon with one colour (pick a swatch or type a hex
colour) and works with any icon pack: each icon is desaturated and colourised with your colour, with a small
brightness lift so light colours (green, yellow...) stay vivid and black stays dark. **Strength** keeps some of the
original colours. It needs no shader build and no extra packages.

## Desktop widgets

Settings → General → Desktop Widgets. Weather, Calendar, Clock, Player and **Image** widgets, each in Small, Medium
and Large. **Widget size** scales every widget and the grid together (60 % to 150 %); widgets snap back onto the
grid when you let go of the slider.

An Image widget shows a picture you choose: press **+ S / M / L** on the Image row and pick a file (needs `zenity`,
`kdialog` or `yad`). The picture is copied to `~/.config/macwidgets/images`, so it keeps working if the original
moves. To change it later use **Edit on Desktop** and press **Choose Image…** on the widget.

## Wallpaper

Changing the wallpaper from Settings, the wallpaper picker (Ctrl+Alt+W) or `ipc call wallpapers` sets the real desktop
wallpaper with **`awww`** (its daemon is started automatically if needed), and the widgets, menus and Liquid Glass follow.
Light/Dark wallpaper pairs (`name-Light.png` / `name-Dark.png`) are applied the same way. Only if `awww` is missing or
fails are the other tools tried: `swww`, Noctalia, `hyprpaper`, `swaybg`. To use your own command, set
`"wallpaperCmd": "your-command {}"` (`{}` is the image path) in `~/.config/macbar/settings.json`. Animated (video)
wallpapers need `mpvpaper` and `ffmpeg`.

The Liquid Glass refracts your wallpaper, so the shell also needs its file path. It looks, in order, at: the
`wallpaperPath` override in `settings.json`, Noctalia's `settings.toml`, `awww`/`swww query`,
`hyprctl hyprpaper listactive`, and `~/.config/hypr/hyprpaper.conf`. If yours isn't detected (swaybg, wpaperd, a custom
script), either pick a wallpaper in the built-in picker (it remembers the path), or set
`"wallpaperPath": "/path/to/image.png"` in `~/.config/macdock/settings.json`. The picker reads `~/Pictures/Wallpapers`
by default (`wallpaperDir`).

## Where things are stored

| Path | Content |
|---|---|
| `~/.config/macbar/settings.json` | Menu bar settings |
| `~/.config/macdock/settings.json`, `pinned.json` | Dock settings and pinned apps |
| `~/.config/macdock/liquidglass.frag.qsb` | Compiled shader cache |
| `~/.config/macwidgets/settings.json` | Desktop widgets, their placement and the widget size |
| `~/.config/macwidgets/images/` | Pictures used by Image widgets |
| `~/.local/share/macshell/` | Installer state, `macshell-update`, backups |
| `~/.cache/macbar/` | Clipboard history helper files (images, timestamps) |
| `~/Pictures/Screenshots` | Default screenshot folder |

Clipboard history is kept on disk (cliphist's database plus `~/.cache/macbar/clip`). Turn it off with `clipHistory: false`
in `~/.config/macbar/settings.json` if you don't want that.

## Fresh Arch install: recommended route

1. `sudo pacman -Syu`, then reboot if the kernel was updated.
2. Install Hyprland **0.55 or newer** and make sure you have a `hyprland.lua` (`hyprctl version` shows the version).
3. `git clone https://github.com/MelodiKnight/MacShell-Plus && cd MacShell-Plus && bash install.sh` and answer yes. It installs every
   dependency (on Arch it can build `yay` for `awww` / `mpvpaper`), starts the Bluetooth, Wi-Fi, power-profile and
   audio services, adds the autostart to `hyprland.lua`, and creates `~/.config/macshell/env`.
4. Log out and back in (or run `sh ~/.local/bin/macshell-start`), then run `bash install.sh --doctor` if anything
   looks wrong. On older hardware add `--low-power`.

**Environment variables** (`QS_ICON_THEME`, `QT_QPA_PLATFORM`, `XDG_CURRENT_DESKTOP`, ...): `macshell-start` sets
sensible ones before it starts the shell, so it works whether it was started by Hyprland, a terminal or a keybind.
Your own go in `~/.config/macshell/env` (the installer creates it with commented examples, including
`QSG_RHI_BACKEND=opengl`, `QSG_RENDER_LOOP=basic` and `QT_QUICK_BACKEND=software` for old graphics).

**Wallpaper after a reboot:** `awww` forgets its image at every shutdown. MacShell remembers the wallpaper you picked
in the picker and puts it back at login (and `macshell-start` runs `awww restore` first). Pick a wallpaper once after
updating and it stays.

## Troubleshooting

| Symptom | Check |
|---|---|
| Glass looks flat / "Normal Blur" | `qsb` missing (install `qt6-shadertools`) — the log shows `[macbar-glass] state: failed`. Or ship a prebuilt `liquidglass.frag.qsb` next to `liquidglass.frag`; it is used as a fallback. |
| Glass shows no wallpaper | Wallpaper not detected: see [Wallpaper](#wallpaper). |
| Changing the wallpaper only changes the widgets and menus | `awww` is not installed or its daemon can't start. Install it, or set `wallpaperCmd` (see [Wallpaper](#wallpaper)); the log shows `[wallpaper] error:`. |
| Blank app icons | No Qt icon theme: `macshell-start` picks your GTK theme or Papirus / WhiteSur / Tela / Adwaita if installed. Otherwise install one (`sudo pacman -S papirus-icon-theme`) or set `QS_ICON_THEME` in `~/.config/macshell/env`. |
| Wallpaper is gone after a reboot | See [Fresh Arch install](#fresh-arch-install-recommended-route). Check `awww` is installed (`bash install.sh --doctor`) and pick the wallpaper once in the picker. |
| Slow or choppy on an old laptop | `bash install.sh --low-power`, and try `QSG_RHI_BACKEND=opengl` in `~/.config/macshell/env`. |
| No notifications | Another daemon owns the D-Bus name. Disable it and restart the shell. |
| Window menu actions, Alt+Tab focus, paste-after-pick, Log Out or the floating Settings window do nothing | Not on a Lua-config Hyprland 0.55+: run `hyprctl dispatch 'hl.dsp.no_op()'`. |
| No window previews / glass behind windows | Quickshell built without Hyprland Toplevel Export, or Settings → Dock Behavior → *Live window capture* is off. |
| Bluetooth shows nothing / won't power on | `systemctl status bluetooth` must be active (`sudo systemctl enable --now bluetooth`), `bluetoothctl show` must list a controller, and `rfkill list bluetooth` must not say *Soft blocked: yes* (the switch in Control Center un-blocks it). Pairing a new device: put it in pairing mode, open Control Center → Bluetooth (it scans for 10 s) and click it. |
| MacShell does not start with Hyprland | Hyprland 0.55+ with `hyprland.lua` ignores `hyprland.conf`: the autostart must be in the Lua file (`bash install.sh` puts it there). Test it by hand with `sh ~/.local/bin/macshell-start`. |
| Log | `qs log` (see `qs --help` for selecting the config). |

## Known issues

**Shell crash with `wl_display#1: error 0: invalid object NNN`** when many windows open/close quickly (a game launching,
spamming terminals) while live window capture runs. A window closes while a capture frame for it is still pending; Hyprland
does not answer that frame, the shell then destroys it, and the compositor drops the Wayland connection. Mitigations:

- Settings → Menu Bar → turn **Real-time glass** off (far fewer captures; the biggest win).
- Settings → Dock Behavior → turn **Live window capture** off.
- The shell already pauses glass captures while windows open/close.
- Auto-restart: the autostart the installer adds (`macshell-start`) already restarts the shell after a crash.

**Glitchy window capture** (previews or glass showing a wrong or stale frame): turn off Settings → Dock Behavior →
**Live window capture**.

Reproduced on Hyprland 0.56.2 / Quickshell 0.3.2.

## Credits

**MacShell** was created by [Rickky](https://github.com/0-ss) (owner), with [vSuol](https://github.com/vsoultann)
(collaborator). The shell, the Dock, the Liquid Glass and MacLock are their work:
[0-ss/MacShell](https://github.com/0-ss/MacShell).

**MacShell Plus** additions by [MelodiKnight](https://github.com/MelodiKnight), written with the help of Claude. Several
were inspired by [end-4's dots-hyprland](https://github.com/end-4/dots-hyprland).

Emoji data from [GitHub gemoji](https://github.com/github/gemoji) (MIT). The Open Runde font is under the SIL Open Font
License (see `OpenRunde-LICENSE.txt` next to the font files).

## License

[MIT](LICENSE). Apple and macOS are trademarks of Apple Inc. This project is not affiliated with or
endorsed by Apple.
