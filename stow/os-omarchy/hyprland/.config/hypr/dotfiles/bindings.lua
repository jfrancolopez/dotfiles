-- Shared Omarchy 4 keybinding overrides.

local function bind_exec(keys, description, command)
  o.rebind(keys, description, command)
end

local function unbind(keys)
  hl.unbind(keys)
end

local function send_shortcut_once(mods, key)
  return function()
    hl.dispatch(hl.dsp.send_key_state({ mods = mods, key = key, state = "down" }))
    hl.timer(function()
      hl.dispatch(hl.dsp.send_key_state({ mods = mods, key = key, state = "up" }))
    end, { timeout = 50, type = "oneshot" })
  end
end

local function active_window_is_terminal()
  local window = hl.get_active_window()
  if not window then return false end
  for _, tag in ipairs(window.tags or {}) do
    if tag:gsub("%*$", "") == "terminal" then return true end
  end
  return false
end

local function active_window_is_folio()
  local window = hl.get_active_window()
  return window ~= nil and (window.class or ""):lower() == "folio"
end

local function universal_shortcut(default_mods, default_key, terminal_mods, terminal_key)
  return function()
    if active_window_is_terminal() then
      send_shortcut_once(terminal_mods, terminal_key)()
    else
      send_shortcut_once(default_mods, default_key)()
    end
  end
end

-- Default terminal for Omarchy launchers that read $TERMINAL directly.
hl.env("TERMINAL", "ghostty")

-- Keep Omarchy's new dynamic keybinding system, but make Super+K show the
-- combined dotfiles registry plus live Omarchy bindings.
unbind("SUPER + K")
bind_exec("SUPER + K", "Dotfiles keybindings and commands", "dotfiles-discovery-menu")

-- Restore the previous terminal and app muscle memory.
unbind("SUPER + RETURN")
unbind("ALT + RETURN")
unbind("SUPER + A")
unbind("ALT + A")
unbind("ALT + C")
unbind("ALT + V")
unbind("SUPER + Q")
unbind("ALT + Q")
unbind("CTRL + SUPER + Q")
unbind("SUPER + W")
unbind("ALT + W")
unbind("CTRL + W")
unbind("SUPER + SHIFT + RETURN")
unbind("SUPER + SHIFT + V")
unbind("ALT + SHIFT + V")
unbind("SUPER + SHIFT + N")
unbind("SUPER + T")
-- Repurposed below for Finder-style delete in Files, preserving transparency
-- toggle behavior in every other window.
unbind("SUPER + BACKSPACE")

bind_exec("SUPER + RETURN", "Terminal", "omarchy-launch-terminal")
bind_exec("ALT + RETURN", "Terminal", "omarchy-launch-terminal")
bind_exec("ALT + SHIFT + RETURN", "Ghostty", 'uwsm-app -- ghostty --working-directory="$(omarchy-cmd-terminal-cwd)"')
bind_exec("SUPER + SHIFT + RETURN", "Alacritty", 'uwsm-app -- alacritty --working-directory "$(omarchy-cmd-terminal-cwd)"')
o.bind("SUPER + A", "Select all", universal_shortcut("CTRL", "A", "SUPER", "A"))
o.bind("ALT + A", "Select all", universal_shortcut("CTRL", "A", "SUPER", "A"))
o.bind("ALT + C", "Universal copy", universal_shortcut("CTRL", "C", "CTRL", "Insert"))
o.bind("ALT + V", "Universal paste", universal_shortcut("CTRL", "V", "SHIFT", "Insert"))
o.bind("SUPER + Q", "Close window", hl.dsp.window.close())
o.bind("ALT + Q", "Close window", hl.dsp.window.close())
bind_exec("CTRL + SUPER + Q", "Lock screen", "omarchy system lock")
bind_exec("CTRL + SHIFT + W", "Close window", "omarchy-close-window")
bind_exec("SUPER + SHIFT + V", "Clipboard manager", "omarchy-shell shell toggle omarchy.clipboard")
bind_exec("ALT + SHIFT + V", "Clipboard manager", "omarchy-shell shell toggle omarchy.clipboard")
bind_exec("SUPER + SHIFT + N", "Quick capture", "omarchy-launch-terminal --title='Quick capture' -- omarchy-notes-capture")

-- Quick surfaces.
bind_exec("CTRL + grave", "Quake terminal", "omarchy-quake toggle")
bind_exec("CTRL + SHIFT + grave", "Quick notes", "omarchy-notes toggle")
bind_exec("CTRL + ALT + grave", "Todo drawer", "omarchy-todo toggle")
o.bind("CTRL + SHIFT + Z", "Toggle floating", hl.dsp.window.float({ action = "toggle" }))

-- Omarchy 4 top bar toggle replacement for the old Waybar toggle.
bind_exec("CTRL + SHIFT + B", "Toggle menu bar", "omarchy toggle bar")

-- Region screenshot.
unbind("SUPER + SHIFT + code:13")
unbind("SUPER + SHIFT + 4")

-- Keep the old root-menu shortcut in addition to Omarchy 4's Super+Space.
unbind("SUPER + SPACE")
bind_exec("SUPER + SPACE", "Omarchy menu", "omarchy-menu toggle root")
unbind("SUPER + ALT + SPACE")
bind_exec("SUPER + ALT + SPACE", "Omarchy menu", "omarchy-menu toggle root")

-- Neovim-style window focus and movement.
unbind("SUPER + LEFT")
unbind("SUPER + RIGHT")
unbind("SUPER + UP")
unbind("SUPER + DOWN")
unbind("SUPER + SHIFT + LEFT")
unbind("SUPER + SHIFT + RIGHT")
unbind("SUPER + SHIFT + UP")
unbind("SUPER + SHIFT + DOWN")
o.bind("CTRL + H", "Focus window left", hl.dsp.focus({ direction = "l" }))
o.bind("CTRL + J", "Focus window down", hl.dsp.focus({ direction = "d" }))
o.bind("CTRL + K", "Focus window up", hl.dsp.focus({ direction = "u" }))
o.bind("CTRL + L", "Focus window right", hl.dsp.focus({ direction = "r" }))
o.bind("CTRL + SHIFT + H", "Move window left", hl.dsp.window.swap({ direction = "l" }))
o.bind("CTRL + SHIFT + J", "Move window down", hl.dsp.window.swap({ direction = "d" }))
o.bind("CTRL + SHIFT + K", "Move window up", hl.dsp.window.swap({ direction = "u" }))
o.bind("CTRL + SHIFT + L", "Move window right", hl.dsp.window.swap({ direction = "r" }))
-- Match the macOS AeroSpace move-window shortcuts while keeping the
-- Ctrl+Shift variants above as compatibility aliases.
o.bind("CTRL + ALT + H", "Move window left", hl.dsp.window.swap({ direction = "l" }))
o.bind("CTRL + ALT + J", "Move window down", hl.dsp.window.swap({ direction = "d" }))
o.bind("CTRL + ALT + K", "Move window up", hl.dsp.window.swap({ direction = "u" }))
o.bind("CTRL + ALT + L", "Move window right", hl.dsp.window.swap({ direction = "r" }))

-- Match AeroSpace's smart resize keys. Hyprland's resize delta is relative to
-- the split tree, so a fixed positive delta can shrink the focused window when
-- it is the right or bottom child. Choose the adjacent split and orient the
-- delta so plus always grows, while minus always shrinks, the focused window.
unbind("SUPER + code:20")
unbind("SUPER + code:21")
unbind("SUPER + SHIFT + code:20")
unbind("SUPER + SHIFT + code:21")

local function interval_overlap(start_a, end_a, start_b, end_b)
  return math.max(0, math.min(end_a, end_b) - math.max(start_a, start_b))
end

local function nearest_neighbor(current, candidate, gap, overlap)
  if not current or gap < current.gap or (gap == current.gap and overlap > current.overlap) then
    return { window = candidate, gap = gap, overlap = overlap }
  end
  return current
end

local function smart_resize(delta)
  return function()
    local active = hl.get_active_window()
    if not active or active.floating or (active.fullscreen or 0) ~= 0 or not active.at or not active.size then
      return
    end

    local ax, ay = active.at.x, active.at.y
    local aw, ah = active.size.x, active.size.y
    local ar, ab = ax + aw, ay + ah
    local horizontal = { left = nil, right = nil }
    local vertical = { up = nil, down = nil }
    local edge_tolerance = 32
    local max_gap = 64

    for _, candidate in ipairs(hl.get_workspace_windows(active.workspace)) do
      if candidate.address ~= active.address
          and candidate.mapped ~= false
          and not candidate.floating
          and (candidate.fullscreen or 0) == 0
          and candidate.at
          and candidate.size then
        local cx, cy = candidate.at.x, candidate.at.y
        local cw, ch = candidate.size.x, candidate.size.y
        local cr, cb = cx + cw, cy + ch
        local vertical_overlap = interval_overlap(ay, ab, cy, cb)
        local horizontal_overlap = interval_overlap(ax, ar, cx, cr)

        if vertical_overlap >= math.min(ah, ch) * 0.5 then
          local overlap_ratio = vertical_overlap / math.min(ah, ch)
          if cr <= ax + edge_tolerance then
            local gap = math.max(0, ax - cr)
            if gap <= max_gap then
              horizontal.left = nearest_neighbor(horizontal.left, candidate, gap, overlap_ratio)
            end
          elseif cx >= ar - edge_tolerance then
            local gap = math.max(0, cx - ar)
            if gap <= max_gap then
              horizontal.right = nearest_neighbor(horizontal.right, candidate, gap, overlap_ratio)
            end
          end
        end

        if horizontal_overlap >= math.min(aw, cw) * 0.5 then
          local overlap_ratio = horizontal_overlap / math.min(aw, cw)
          if cb <= ay + edge_tolerance then
            local gap = math.max(0, ay - cb)
            if gap <= max_gap then
              vertical.up = nearest_neighbor(vertical.up, candidate, gap, overlap_ratio)
            end
          elseif cy >= ab - edge_tolerance then
            local gap = math.max(0, cy - ab)
            if gap <= max_gap then
              vertical.down = nearest_neighbor(vertical.down, candidate, gap, overlap_ratio)
            end
          end
        end
      end
    end

    local choices = {}
    if horizontal.left then
      table.insert(choices, { axis = "x", delta = -delta, edge = "left", gap = horizontal.left.gap, overlap = horizontal.left.overlap })
    end
    if horizontal.right then
      table.insert(choices, { axis = "x", delta = delta, edge = "right", gap = horizontal.right.gap, overlap = horizontal.right.overlap })
    end
    if vertical.up then
      table.insert(choices, { axis = "y", delta = -delta, edge = "top", gap = vertical.up.gap, overlap = vertical.up.overlap })
    end
    if vertical.down then
      table.insert(choices, { axis = "y", delta = delta, edge = "bottom", gap = vertical.down.gap, overlap = vertical.down.overlap })
    end

    if #choices == 0 then
      return
    end

    local cursor = hl.get_cursor_pos()
    local choice
    if cursor and cursor.x >= ax and cursor.x <= ar and cursor.y >= ay and cursor.y <= ab then
      local distances = {
        left = cursor.x - ax,
        right = ar - cursor.x,
        top = cursor.y - ay,
        bottom = ab - cursor.y,
      }
      for _, candidate in ipairs(choices) do
        if not choice or distances[candidate.edge] < distances[choice.edge] then
          choice = candidate
        end
      end
    else
      for _, candidate in ipairs(choices) do
        if not choice
            or candidate.overlap > choice.overlap
            or (candidate.overlap == choice.overlap and candidate.gap < choice.gap) then
          choice = candidate
        end
      end
    end

    local x_delta = choice.axis == "x" and choice.delta or 0
    local y_delta = choice.axis == "y" and choice.delta or 0
    hl.dispatch(hl.dsp.window.resize({ x = x_delta, y = y_delta, relative = true, window = active }))
  end
end

o.bind("CTRL + equal", "Grow focused window", smart_resize(50))
o.bind("CTRL + SHIFT + equal", "Grow focused window", smart_resize(50))
o.bind("CTRL + minus", "Shrink focused window", smart_resize(-50))

-- Aerospace-style workspace navigation.
for workspace = 1, 10 do
  local stock_key = "code:" .. tostring(workspace + 9)
  unbind("SUPER + " .. stock_key)
  unbind("SUPER + SHIFT + " .. stock_key)
  unbind("SUPER + ALT + SHIFT + " .. stock_key)
  unbind("SUPER + SHIFT + ALT + " .. stock_key)
  unbind("SUPER + " .. tostring(workspace))
  unbind("SUPER + SHIFT + " .. tostring(workspace))
  unbind("SUPER + ALT + SHIFT + " .. tostring(workspace))
  unbind("SUPER + SHIFT + ALT + " .. tostring(workspace))
end

bind_exec("SUPER + SHIFT + 4", "Region screenshot", "omarchy-capture-screenshot region")

-- Ctrl+1..9 select the focused monitor's per-monitor workspace slots.
for workspace = 1, 9 do
  local key = tostring(workspace)
  unbind("CTRL + " .. key)
  unbind("CTRL + SHIFT + " .. key)
  o.bind("CTRL + " .. key, "Workspace " .. workspace, o.workspaces.focus(workspace))
  o.bind("CTRL + SHIFT + " .. key, "Move window to workspace " .. workspace, o.workspaces.move_window(workspace))
end

for workspace = 5, 8 do
  local key = tostring(workspace - 4)
  unbind("CTRL + SUPER + " .. key)
  unbind("CTRL + ALT + " .. key)
  unbind("CTRL + SUPER + SHIFT + " .. key)
  unbind("CTRL + ALT + SHIFT + " .. key)
  o.bind("CTRL + SUPER + " .. key, "Workspace " .. workspace, o.workspaces.focus(workspace))
  o.bind("CTRL + ALT + " .. key, "Workspace " .. workspace, o.workspaces.focus(workspace))
  o.bind("CTRL + SUPER + SHIFT + " .. key, "Move window to workspace " .. workspace, o.workspaces.move_window(workspace))
  o.bind("CTRL + ALT + SHIFT + " .. key, "Move window to workspace " .. workspace, o.workspaces.move_window(workspace))
end

-- Repair the remaining Omarchy 4.0.0 defaults whose code:N keys register as
-- blank bindings under Hyprland 0.56.
local resize_repairs = {
  { "SUPER + ALT", "minus", "Expand window left a little", -25, 0 },
  { "SUPER + ALT", "equal", "Shrink window left a little", 25, 0 },
  { "SUPER + SHIFT + ALT", "minus", "Shrink window up a little", 0, -25 },
  { "SUPER + SHIFT + ALT", "equal", "Expand window down a little", 0, 25 },
  { "SUPER + CTRL", "minus", "Expand window left a lot", -300, 0 },
  { "SUPER + CTRL", "equal", "Shrink window left a lot", 300, 0 },
  { "SUPER + CTRL + SHIFT", "minus", "Shrink window up a lot", 0, -300 },
  { "SUPER + CTRL + SHIFT", "equal", "Expand window down a lot", 0, 300 },
}

for _, repair in ipairs(resize_repairs) do
  o.rebind(
    repair[1] .. " + " .. repair[2],
    repair[3],
    hl.dsp.window.resize({ x = repair[4], y = repair[5], relative = true })
  )
end

for index = 1, 5 do
  o.bind("SUPER + ALT + " .. index, "Switch to group window " .. index, hl.dsp.group.active({ index = index }))
end

bind_exec("SUPER + SHIFT + F23", "Omarchy menu", "omarchy-menu toggle root")
bind_exec("SUPER + ALT + bracketleft", "Make webcam overlay smaller", "omarchy-capture-webcam-resize smaller")
bind_exec("SUPER + ALT + bracketright", "Make webcam overlay larger", "omarchy-capture-webcam-resize larger")

for panel = 1, 9 do
  local keys = panel <= 4 and "SUPER + CTRL + ALT + " .. panel or "SUPER + CTRL + " .. panel
  bind_exec(keys, "Bar panel " .. panel, "omarchy-shell -q shell togglePanelAt right " .. panel)
end

-- App launchers.
unbind("ALT + B")
bind_exec("ALT + B", "Default browser", "omarchy-launch-browser")
bind_exec("ALT + SHIFT + B", "Firefox", "uwsm-app -- firefox")

-- Match Finder's Command+Backspace inside Files: Folio's Delete key moves the
-- selection to Trash. Outside Folio, retain Omarchy's transparency toggle.
o.bind("SUPER + BACKSPACE", "Delete in Files / Toggle transparency", function()
  if active_window_is_folio() then
    send_shortcut_once("", "Delete")()
  else
    hl.dispatch(hl.dsp.exec_cmd("omarchy-hyprland-window-transparency-toggle"))
  end
end)

-- Keep quick surfaces clean and reusable.
o.window("^(omarchy-quick-notes|omarchy-todo-drawer|omarchy-quake-terminal)$", { float = true })
o.window("^(omarchy-quick-notes|omarchy-todo-drawer|omarchy-quake-terminal)$", { border_size = 0 })
o.window("^omarchy-quick-notes$", { opacity = "0.96 0.92" })
o.window("^omarchy-todo-drawer$", { opacity = "0.96 0.92" })
o.window("^omarchy-quake-terminal$", { opacity = "0.97 0.94" })

-- Keep personal keybinding policy after all Omarchy defaults and app bindings.
-- This module is loaded after default.hypr.omarchy, so upgrades cannot restore
-- these shortcuts over the user's choices.
for workspace = 1, 5 do
  unbind("SUPER + " .. tostring(workspace))
end
for workspace = 6, 9 do
  unbind("SUPER + " .. tostring(workspace))
end
unbind("SUPER + 0")
unbind("SUPER + SHIFT + P")
unbind("SUPER + CTRL + Z")

-- Use Alt + grave for dictation on every Omarchy host. Super + Space remains
-- Omarchy's root menu; the NOX profile swaps the physical Alt and Super keys.
unbind("ALT + SPACE")
unbind("SUPER + CTRL + X")
if o.dictation_installed and o.dictation_installed() then
  bind_exec("ALT + grave", "Toggle dictation", "omarchy-dictation toggle")
  unbind("F9")
  o.bind_hold("F9", "Start dictation (push-to-talk)", "omarchy-dictation start", "Stop dictation (push-to-talk)", "omarchy-dictation stop")
end

-- Optional macOS-style Command+Tab switching. Keep the shared Omarchy layer
-- loadable on machines where the third-party plugin has not been installed.
local quickswitch_bindings = os.getenv("HOME") .. "/.config/omarchy/plugins/ehlxr.quickswitch/task-switch-bindings.lua"
local quickswitch_file = io.open(quickswitch_bindings, "r")
if quickswitch_file then
  quickswitch_file:close()
  dofile(quickswitch_bindings)
end
