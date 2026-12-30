-- See https://wiki.hypr.land/Configuring/Basics/Window-Rules/
-- and https://wiki.hypr.land/Configuring/Basics/Workspace-Rules/

-- Example window rules that are useful

local suppressMaximizeRule = hl.window_rule({
    -- Ignore maximize requests from all apps. You'll probably like this.
    name  = "suppress-maximize-events",
    match = { class = ".*" },

    suppress_event = "maximize",
})
-- suppressMaximizeRule:set_enabled(false)

hl.window_rule({
    -- Fix some dragging issues with XWayland
    name  = "fix-xwayland-drags",
    match = {
        class      = "^$",
        title      = "^$",
        xwayland   = true,
        float      = true,
        fullscreen = false,
        pin        = false,
    },

    no_focus = true,
})

-- Layer rules also return a handle.
-- local overlayLayerRule = hl.layer_rule({
--     name  = "no-anim-overlay",
--     match = { namespace = "^my-overlay$" },
--     no_anim = true,
-- })
-- overlayLayerRule:set_enabled(false)

-- Hyprland-run windowrule
hl.window_rule({
    name  = "move-hyprland-run",
    match = { class = "hyprland-run" },

    move  = "20 monitor_h-120",
    float = true,
})

hl.window_rule({
  match = {
    class = ".*",
    fullscreen = true,
  },
  idle_inhibit = "fullscreen",
})

hl.window_rule({
    match = { class = "firefox" },
    idle_inhibit = "fullscreen",
})

hl.window_rule({
    match = { class = "mpv" },
    idle_inhibit = "always",
})

-- Tema aktif diterapkan oleh pemilih tema di dashboard.
local glass_theme = true
local anime_night = true

if glass_theme then
    -- Hyprland menggunakan satu palet bayangan untuk semua jendela, termasuk Kitty.
    hl.config({
        decoration = {
            blur = {
                size = anime_night and 5 or 7,
                passes = 1,
                vibrancy = anime_night and 0.06 or 0.1696,
            },
            shadow = {
                enabled = true,
                range = anime_night and 8 or 18,
                render_power = 3,
                color = anime_night and "rgba(03061573)" or "rgba(0b1225a6)",
                color_inactive = "rgba(080e1e66)",
            },
        },
    })
    hl.layer_rule({
        name = "glass-layer-blur",
        match = { namespace = anime_night and "^(quickshell-bar|rofi|dunst|rara-overlay|quickshell-sidebar)$" or "^(quickshell-bar|rofi|dunst)$" },
        blur = true,
        ignore_alpha = 0.05,
    })
end

hl.window_rule({
    name = "app-cyberbox",
    match = { class = ".*" },
    border_size = glass_theme and 1 or 2,
    rounding = anime_night and 12 or glass_theme and 18 or 14,
    rounding_power = glass_theme and 2.0 or 1.0,
    border_color = "rgba(8baaffcc) rgba(b3a1e8aa) 45deg rgba(303b57cc)",
})

hl.layer_rule({
    name = "tracking-background-blur",
    match = { namespace = "^resolusi27$" },
    blur = true,
    ignore_alpha = 0.05,
})


hl.layer_rule({
    name = "dashboard-background-blur",
    match = { namespace = "^quickshell-dashboard$" },
    blur = true,
    ignore_alpha = 0.05,
})
