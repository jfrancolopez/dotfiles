-- NOX touchpad preferences layered over Omarchy input defaults.

-- Preserve Omarchy's current keyboard options (including any layout switching)
-- and apply the Alt/Super swap only to the built-in keyboard. Keeping the
-- virtual keyboard unswapped is important: Hyprland uses it to forward
-- shortcuts such as Super+A to Ghostty and other applications.
local current_kb_options = hl.get_config("input.kb_options") or "omarchy:shift_caps_compose"
local base_options = {}
for option in current_kb_options:gmatch("[^,]+") do
  if option ~= "altwin:swap_alt_win" then
    table.insert(base_options, option)
  end
end
local base_kb_options = table.concat(base_options, ",")
if base_kb_options == "" then
  base_kb_options = "omarchy:shift_caps_compose"
end
local built_in_kb_options = base_kb_options .. ",altwin:swap_alt_win"

hl.config({
  input = {
    kb_options = base_kb_options,
    touchpad = {
      natural_scroll = true,
      tap_to_click = true,
      disable_while_typing = true,
      clickfinger_behavior = true,
      scroll_factor = 0.4,
    },
  },
})

hl.device({
  name = "at-translated-set-2-keyboard",
  kb_options = built_in_kb_options,
})
