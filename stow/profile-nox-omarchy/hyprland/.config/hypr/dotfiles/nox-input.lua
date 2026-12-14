-- NOX touchpad preferences layered over Omarchy input defaults.

-- Preserve Omarchy's current keyboard options (including any layout switching)
-- while swapping Alt and Super on this laptop only.
local kb_options = hl.get_config("input.kb_options") or "omarchy:shift_caps_compose"
if not kb_options:find("altwin:swap_alt_win", 1, true) then
  kb_options = kb_options .. ",altwin:swap_alt_win"
end

hl.config({
  input = {
    kb_options = kb_options,
    touchpad = {
      natural_scroll = true,
      tap_to_click = true,
      disable_while_typing = true,
      clickfinger_behavior = true,
      scroll_factor = 0.4,
    },
  },
})
