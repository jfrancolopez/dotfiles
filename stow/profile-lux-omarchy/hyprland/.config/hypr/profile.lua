-- Preserve compose and layout options. Leave external and virtual keyboards alone.
local options = hl.get_config("input.kb_options") or "omarchy:shift_caps_compose"
if not ("," .. options .. ","):find(",altwin:swap_alt_win,", 1, true) then
  options = (options == "" and "" or options .. ",") .. "altwin:swap_alt_win"
end
hl.device({
  name = "microsoft-surface-type-cover-keyboard",
  kb_options = options,
})

hl.device({
  name = "microsoft-surface-type-cover-touchpad",
  natural_scroll = true,
  tap_to_click = true,
  disable_while_typing = true,
  clickfinger_behavior = true,
  scroll_factor = 0.4,
})
