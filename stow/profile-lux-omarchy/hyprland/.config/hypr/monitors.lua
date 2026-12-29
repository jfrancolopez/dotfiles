-- Surface Pro 7: 2736x1824 at 2x. Let external displays choose their own scale.
local omarchy_monitor_scale = 2

hl.monitor({ output = "eDP-1", mode = "preferred", position = "auto", scale = omarchy_monitor_scale })
hl.monitor({ output = "", mode = "preferred", position = "auto", scale = "auto" })
