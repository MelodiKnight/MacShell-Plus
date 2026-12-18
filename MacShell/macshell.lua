-- >>> MacShell module (added by install.sh) >>>
-- autostart (remove other bars / docks / notification daemons first).
-- install.sh adds this for you; macshell-start waits for the compositor and restarts the shell if it crashes.
hl.on("hyprland.start", function()
    hl.exec_cmd("awww-daemon")
    -- Install/update Hypridle's before_sleep_cmd hook (lid close is covered when it suspends).
    hl.exec_cmd("sh ~/.config/quickshell/MacLock/enable-sleep-lock.sh")
    hl.exec_cmd("sh ~/.local/bin/macshell-start")
    -- the icon / pointer theme picked in Settings > Icons & Cursor (does nothing until one was picked)
    hl.exec_cmd("sh -c '[ -f ~/.config/macshell/theme.json ] && ~/.local/bin/macshell-theme apply'")
    hl.exec_cmd("sh -c 'sleep 20; [ -f ~/.config/macshell/theme.json ] && nice -n 15 ~/.local/bin/macshell-theme fix-icons --quiet'")
end)
-- The Settings window floats and centres itself: the shell registers its own window rule at start-up, so this file needs none.

-- keybinds (the name after -c is the config folder name, case-sensitive)
local qs = "qs -c MacShell ipc call "

hl.bind("SUPER + Z",          hl.dsp.exec_cmd(qs .. "settings toggle"))
hl.bind("SUPER + V",          hl.dsp.exec_cmd(qs .. "spotlight clipboard"))
hl.bind("SUPER + period",     hl.dsp.exec_cmd(qs .. "spotlight emoji"))
hl.bind("SUPER + Space",      hl.dsp.exec_cmd(qs .. "spotlight toggle"))
hl.bind("ALT + TAB",          hl.dsp.exec_cmd(qs .. "switcher next"))
hl.bind("CTRL + ALT + W",     hl.dsp.exec_cmd(qs .. "wallpapers toggle"))
hl.bind("PRINT",              hl.dsp.exec_cmd(qs .. "screenshot region"))

-- Hardware keys (laptop buttons too): volume, mute, brightness, media. MacShell handles them itself and shows its
-- on-screen display. If the shell is not running, wpctl / brightnessctl do the work instead.
-- "locked" keeps the keys working on the lock screen. Any earlier bind on the same key is dropped first, so a key never fires twice.
local function hw(action, fallback)
    return "sh -c '" .. qs .. "hardware " .. action .. " >/dev/null 2>&1 || " .. fallback .. "'"
end
local hwkeys = {
    { "XF86AudioRaiseVolume",  hw("volumeUp",       "wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"),   true  },
    { "XF86AudioLowerVolume",  hw("volumeDown",     "wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"),        true  },
    { "XF86AudioMute",         hw("mute",           "wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"),       false },
    { "XF86AudioMicMute",      hw("micMute",        "wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"),     false },
    { "XF86MonBrightnessUp",   hw("brightnessUp",   "brightnessctl -q -c backlight set 5%+ 2>/dev/null || ddcutil setvcp 10 + 5"),                      true  },
    { "XF86MonBrightnessDown", hw("brightnessDown", "brightnessctl -q -n1 -c backlight set 5%- 2>/dev/null || ddcutil setvcp 10 - 5"),                  true  },
    { "XF86KbdBrightnessUp",   "brightnessctl -q -d '*kbd_backlight*' set 10%+",                         true  },
    { "XF86KbdBrightnessDown", "brightnessctl -q -d '*kbd_backlight*' set 10%-",                         true  },
    { "XF86AudioPlay",         "playerctl play-pause",                                                   false },
    { "XF86AudioPause",        "playerctl pause",                                                        false },
    { "XF86AudioNext",         "playerctl next",                                                         false },
    { "XF86AudioPrev",         "playerctl previous",                                                     false },
}
for _, k in ipairs(hwkeys) do
    pcall(hl.unbind, k[1])
    hl.bind(k[1], hl.dsp.exec_cmd(k[2]), { locked = true, repeating = k[3] })
end

-- MacLock (lock screen)
hl.bind("SUPER + L",          hl.dsp.exec_cmd("sh ~/.config/quickshell/MacLock/lock-via-ipc.sh"))

-- ── MacShell Plus ──
-- blur behind the workspace overview, the low battery popup and the second screen picker
hl.layer_rule({ name = "macoverview", match = { namespace = "macoverview" }, blur = true, ignore_alpha = 0.3, no_anim = true })
hl.layer_rule({ name = "macbattery",  match = { namespace = "macbattery"  }, blur = true, ignore_alpha = 0.3, no_anim = true })
hl.layer_rule({ name = "macscreens",  match = { namespace = "macscreens"  }, blur = true, ignore_alpha = 0.3, no_anim = true })

-- Each of these replaces an earlier bind on the same key. Do not want one? Delete its line.
-- (install.sh writes this file again on every update: keep your own binds in hyprland.lua, after require("macshell").)
local plus_binds = {
    { "SUPER + Escape",           qs .. "settings toggle",         "MacShell: System Settings" },
    { "SUPER + Tab",              qs .. "overview toggle",         "MacShell: Workspace overview (type to search)" },
    { "ALT + SHIFT + TAB",        qs .. "switcher prev",           "MacShell: Switcher previous" },
    { "SUPER + N",                qs .. "notifications open",      "MacShell: Notification Center" },
    { "SUPER + SHIFT + N",        qs .. "notifications clear",     "MacShell: Clear notifications" },
    { "SUPER + A",                qs .. "controlcenter toggle",    "MacShell: Control Center" },
    { "SUPER + K",                qs .. "clock open",              "MacShell: Clock app" },
    { "SUPER + G",                qs .. "gaming toggle",           "MacShell: Game Mode" },
    { "SUPER + SHIFT + E",        qs .. "widgets toggle",          "MacShell: Toggle widget edit mode" },
    { "CTRL + SUPER + T",         qs .. "wallpapers toggle",       "MacShell: Wallpaper picker" },
    { "SUPER + SHIFT + S",        qs .. "screenshot region",       "MacShell: Screenshot region" },
    { "SUPER + SHIFT + W",        qs .. "screenshot window",       "MacShell: Screenshot window" },
    { "SHIFT + Print",            qs .. "screenshot screen",       "MacShell: Screenshot full screen" },
    { "CTRL + SUPER + P",         qs .. "screens toggle",          "MacShell: Second screen (duplicate / extend)" },
    { "XF86Display",              qs .. "screens toggle",          "MacShell: Second screen (duplicate / extend)" },
    { "CTRL + SUPER + SHIFT + D", "sh -c '~/.local/bin/macshell-darkmode-toggle'", "MacShell: Toggle light / dark" },
    { "CTRL + SUPER + R",         "sh ~/.local/bin/macshell-restart", "MacShell: Restart the shell" },
}
for _, b in ipairs(plus_binds) do
    pcall(hl.unbind, b[1])
    hl.bind(b[1], hl.dsp.exec_cmd(b[2]), { description = b[3] })
end
-- tap Super alone: workspace overview (a release bind: it does not fire after Super + another key)
pcall(hl.unbind, "SUPER_L")
hl.bind("SUPER_L", hl.dsp.exec_cmd(qs .. "overview toggle"), { release = true, description = "MacShell: Workspace overview (tap Super)" })

-- follow apps that ask for attention (a link clicked in an app brings the browser forward)
hl.config({ misc = { focus_on_activate = true } })
-- <<< MacShell module <<<
