-- Omarchy 4 profile behavior for nox.

hl.config({ misc = { vrr = 1 } })
require("hypr.dotfiles.nox-input")
o.rebind("ALT + B", "Brave", "uwsm-app -- brave")
o.bind("SUPER + SHIFT + ESCAPE", "Reset input stack", "sh -lc 'voxtype record cancel; hyprctl dispatch submap reset; pkill fcitx5; uwsm-app -- fcitx5 --disable notificationitem'")
