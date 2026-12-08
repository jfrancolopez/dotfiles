-- Input for fornax.
hl.config({
    input = {
        kb_options = "compose:caps",
        -- Match the responsive, accelerating feel of macOS.
        sensitivity = 0.10,
        accel_profile = "adaptive",
        touchpad = {
            natural_scroll = true,
            tap_to_click = true,
            disable_while_typing = true,
            clickfinger_behavior = true,
            scroll_factor = 0.4,
        },
    },
    -- Automatic mode avoids the known Intel+iGPU/NVIDIA multi-GPU cursor
    -- blit failures in Hyprland/Aquamarine.
    cursor = {
        no_hardware_cursors = 2,
        use_cpu_buffer = 2,
    },
})

-- Swap Alt and Super only on Fornax's built-in keyboard. Hyprland exposes
-- this internal keyboard through the ITE USB controller; external keyboards
-- retain their normal modifier positions.
hl.device({
    name = "ite-tech.-inc.-ite-device(8258)-keyboard",
    kb_options = "compose:caps,altwin:swap_alt_win",
})

-- Reset input stack
o.bind("SUPER + SHIFT + ESCAPE", "Reset input stack", "sh -lc 'voxtype record cancel; hyprctl dispatch submap reset; pkill fcitx5; uwsm-app -- fcitx5 --disable notificationitem'")
