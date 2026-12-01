-- Generic form lets Omarchy's display panel persist future scale changes.
local omarchy_gdk_scale = 2
local omarchy_monitor_scale = 1.6

hl.env("GDK_SCALE", tostring(omarchy_gdk_scale))
hl.monitor({ output = "", mode = "preferred", position = "auto", scale = omarchy_monitor_scale })
-- Philips LEFT - Portrait
hl.monitor({output="DP-2", mode="preferred", position="0x0", scale=1.6, transform=3})

-- Samsung RIGHT - Landscape
hl.monitor({output="DP-3", mode="preferred", position="1350x336", scale=1.6, transform=0})
-- Samsung as default startup monitor
hl.config({
    cursor = {
        default_monitor = "DP-3"
    }
})
