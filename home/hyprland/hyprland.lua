hl.monitor({ output = "", mode = "preferred", position = "auto", scale = "auto" })
-- Hyprland only takes scales that divide the panel into whole pixels; for 1080p that is 1 or 1.2, nothing between.
hl.monitor({ output = "eDP-1", mode = "preferred", position = "auto", scale = 1 })
hl.monitor({ output = "HDMI-A-1", mode = "2560x1440@59.95", position = "auto", scale = 1.066667 })

hl.env("XCURSOR_THEME", "@cursorTheme@")
hl.env("XCURSOR_SIZE", "@cursorSize@")

hl.config({
  general = {
    gaps_in = 3,
    gaps_out = 6,
    border_size = 2,
    col = { active_border = "rgb(@accent@)", inactive_border = "rgb(@inactive@)" },
    layout = "dwindle",
  },
  decoration = {
    rounding = 14,
    dim_inactive = true,
    dim_strength = 0.1,
    blur = { enabled = true, size = 6, passes = 3, vibrancy = 0.2, popups = true },
    shadow = { enabled = true, range = 30, render_power = 3, offset = "0 6", color = "rgba(00000066)" },
  },
  dwindle = { preserve_split = true },
  scrolling = { fullscreen_on_one_column = true },
  input = {
    kb_layout = "us",
    follow_mouse = 2,
    touchpad = { natural_scroll = true, tap_to_click = true, disable_while_typing = true },
  },
  misc = {
    disable_hyprland_logo = true,
    force_default_wallpaper = 0,
    background_color = "rgb(@background@)",
    focus_on_activate = true,
    key_press_enables_dpms = true,
    mouse_move_enables_dpms = true,
  },
  ecosystem = { no_update_news = true, no_donation_nag = true },
})

hl.curve("smooth", { type = "bezier", points = { { 0.23, 1 }, { 0.32, 1 } } })
hl.animation({ leaf = "global", enabled = true, speed = 4, bezier = "smooth" })
hl.animation({ leaf = "windows", enabled = true, speed = 4, bezier = "smooth", style = "popin 85%" })
hl.animation({ leaf = "workspaces", enabled = true, speed = 4, bezier = "smooth", style = "slide" })
hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })

-- Noctalia animates its own surfaces, so Hyprland must not.
hl.layer_rule({
  match = { namespace = "^noctalia-(bar-.+|notification|dock|panel|attached-panel|osd|window-switcher)$" },
  no_anim = true,
  blur = true,
  blur_popups = true,
  ignore_alpha = 0.4,
})

hl.window_rule({
  match = { class = "dev.noctalia.Noctalia" },
  float = true,
  size = "monitor_w*0.5625 monitor_h*0.85",
})
hl.window_rule({
  match = { title = "Picture.in.[Pp]icture" },
  float = true,
  pin = true,
  move = "(monitor_w-window_w-20) (monitor_h-window_h-20)",
})

local shortcuts = { string.format("%-28s %s", "SUPER (tap)", "launcher") }
local function bind(keys, description, action, flags)
  shortcuts[#shortcuts + 1] = string.format("%-28s %s", keys, description)
  hl.bind(keys, action, flags)
end
local function run(command)
  return hl.dsp.exec_cmd(command)
end
local function shell(command)
  return run("noctalia msg " .. command)
end

hl.bind("SUPER + SUPER_L", shell("panel-toggle launcher"), { release = true })
bind("SUPER + Return", "terminal", run("ghostty"))
bind("SUPER + E", "files", run("luciole"))
bind("SUPER + S", "control centre", shell("panel-toggle control-center"))
bind("SUPER + V", "clipboard", shell("panel-toggle clipboard"))
bind("SUPER + Y", "wallpaper", shell("panel-toggle wallpaper"))
bind("SUPER + I", "shell settings", shell("settings-toggle"))
bind("SUPER + X", "session menu", shell("panel-toggle session"))
bind("SUPER + ALT + L", "lock", shell("session lock"))
bind("SUPER + ALT + V", "VPN chooser", run("vpn-toggle"))
bind("ALT + Tab", "window switcher", shell("window-switcher hold"))
bind("ALT + SHIFT + Tab", "window switcher, backwards", shell("window-switcher hold reverse"))

bind("SUPER + Q", "close window", hl.dsp.window.close())
bind("SUPER + F", "fullscreen", hl.dsp.window.fullscreen({ mode = "fullscreen" }))
bind("SUPER + M", "maximise", hl.dsp.window.fullscreen({ mode = "maximized" }))
bind("SUPER + T", "float or tile", hl.dsp.window.float())
bind("SUPER + P", "pin a floating window", hl.dsp.window.pin())
bind("SUPER + W", "group windows as tabs", hl.dsp.group.toggle())
bind("SUPER + bracketright", "next tab in group", hl.dsp.group.next())
bind("SUPER + bracketleft", "previous tab in group", hl.dsp.group.prev())
bind("SUPER + minus", "narrower", hl.dsp.window.resize({ x = -80, y = 0, relative = true }), { repeating = true })
bind("SUPER + equal", "wider", hl.dsp.window.resize({ x = 80, y = 0, relative = true }), { repeating = true })
bind("SUPER + SHIFT + minus", "shorter", hl.dsp.window.resize({ x = 0, y = -80, relative = true }), { repeating = true })
bind("SUPER + SHIFT + equal", "taller", hl.dsp.window.resize({ x = 0, y = 80, relative = true }), { repeating = true })
bind("SUPER + mouse:272", "drag to move (left button)", hl.dsp.window.drag(), { mouse = true })
bind("SUPER + mouse:273", "drag to resize (right button)", hl.dsp.window.resize(), { mouse = true })

for _, pair in ipairs({ { "H", "left" }, { "J", "down" }, { "K", "up" }, { "L", "right" } }) do
  local key, direction = table.unpack(pair)
  for _, k in ipairs({ key, direction }) do
    bind("SUPER + " .. k, "focus " .. direction, hl.dsp.focus({ direction = direction }))
    bind("SUPER + SHIFT + " .. k, "move window " .. direction, hl.dsp.window.move({ direction = direction }))
  end
  bind("SUPER + CTRL + " .. direction, "focus monitor " .. direction, hl.dsp.focus({ monitor = direction:sub(1, 1) }))
  bind(
    "SUPER + CTRL + SHIFT + " .. direction,
    "move window to monitor " .. direction,
    hl.dsp.window.move({ monitor = direction:sub(1, 1) })
  )
end

for i = 1, 10 do
  bind("SUPER + " .. i % 10, "workspace " .. i, hl.dsp.focus({ workspace = i }))
  bind("SUPER + SHIFT + " .. i % 10, "move window to workspace " .. i, hl.dsp.window.move({ workspace = i }))
end
bind("SUPER + Page_Down", "next workspace", hl.dsp.focus({ workspace = "+1" }))
bind("SUPER + Page_Up", "previous workspace", hl.dsp.focus({ workspace = "-1" }))
bind("SUPER + SHIFT + Page_Down", "move window to next workspace", hl.dsp.window.move({ workspace = "+1" }))
bind("SUPER + SHIFT + Page_Up", "move window to previous workspace", hl.dsp.window.move({ workspace = "-1" }))
bind("SUPER + mouse_down", "next workspace (scroll)", hl.dsp.focus({ workspace = "+1" }))
bind("SUPER + mouse_up", "previous workspace (scroll)", hl.dsp.focus({ workspace = "-1" }))
bind("SUPER + space", "scratch area", hl.dsp.workspace.toggle_special("scratch"))
bind("SUPER + SHIFT + space", "move window to scratch area", hl.dsp.window.move({ workspace = "special:scratch" }))

local layouts = {
  { "dwindle", "layout-dashboard" },
  { "master", "layout-sidebar" },
  { "scrolling", "layout-columns" },
  { "monocle", "stack-2" },
}
local current = 1
hl.plugin.load("@overview@")
bind("SUPER + O", "workspace overview", function()
  hl.plugin.overview.toggle()
end)

bind("SUPER + G", "next layout", function()
  current = current % #layouts + 1
  local name, icon = table.unpack(layouts[current])
  hl.config({ general = { layout = name } })
  hl.exec_cmd("noctalia msg osd-show " .. icon .. " " .. name)
end)

bind("Print", "screenshot a region", shell("screenshot-region"))
bind("SHIFT + Print", "screenshot the screen", shell("screenshot-fullscreen"))
bind("ALT + Print", "screenshot the window", shell("screenshot-window"))
bind("SUPER + Print", "screenshot and annotate", shell("screenshot-annotate"))

local held = { locked = true, repeating = true }
hl.bind("XF86AudioRaiseVolume", shell("volume-up"), held)
hl.bind("XF86AudioLowerVolume", shell("volume-down"), held)
hl.bind("XF86MonBrightnessUp", shell("brightness-up"), held)
hl.bind("XF86MonBrightnessDown", shell("brightness-down"), held)
hl.bind("XF86AudioMute", shell("volume-mute"), { locked = true })
hl.bind("XF86AudioMicMute", shell("mic-mute"), { locked = true })
hl.bind("XF86AudioPlay", shell("media toggle"), { locked = true })
hl.bind("XF86AudioNext", shell("media next"), { locked = true })
hl.bind("XF86AudioPrev", shell("media previous"), { locked = true })

shortcuts[#shortcuts + 1] = string.format("%-28s %s", "SUPER + SHIFT + slash", "this list")
hl.bind(
  "SUPER + SHIFT + slash",
  run("printf '%s\\n' '" .. table.concat(shortcuts, "' '") .. "' | noctalia dmenu --prompt Shortcuts")
)
