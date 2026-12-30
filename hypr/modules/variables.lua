-- Refer to https://wiki.hypr.land/Configuring/Variables/
terminal    = "kitty"
fileManager = "thunar"
-- Super+Space hanya menutup launcher aplikasi milik pengguna ini.
menu        = [[pkill -u "$(id -u)" -fx '(/usr/bin/)?rofi -show drun' || exec rofi -show drun]]
browser     = "firefox"
browser2    = "google-chrome-stable"
-- https://wiki.hypr.land/Configuring/Variables/#general

hl.config({
    general = {
        gaps_in = 5,
        gaps_out = { top = 0, right = 10, bottom = 10, left = 10 },

        border_size = 2,

        -- https://wiki.hypr.land/Configuring/Variables/#variable-types for info about colors
        col = {
            active_border = { colors = { "rgba(33ccffee)", "rgba(00ff99ee)" }, angle = 45 },
            inactive_border = "rgba(595959aa)",
        },

        -- Set to true to enable resizing windows by clicking and dragging on borders and gaps
        resize_on_border = true,

        -- Please see https://wiki.hypr.land/Configuring/Advanced-and-Cool/Tearing/ before you turn this on
        allow_tearing = false,

        layout = "dwindle"
    },

    -- https://wiki.hypr.land/Configuring/Variables/#decoration
    decoration = {
        rounding = 10,
        rounding_power = 2,

        -- Change transparency of focused and unfocused windows
        active_opacity = 1.0,
        inactive_opacity = 1.0,

        shadow = {
            enabled = true,
            range = 4,
            render_power = 3,
            color = "rgba(1a1a1aee)"
        },

        blur = {
            enabled = true,
            size = 7,
            passes = 1,
            new_optimizations = true,
            vibrancy = 0.1696
        },
    },

    animations = {
        enabled = true,
    },
})

-- Default curves and animations, see https://wiki.hypr.land/Configuring/Advanced-and-Cool/Animations/
hl.curve("default",         { type = "bezier", points = { {0.25, 0.10}, {0.25, 1.00} } })
hl.curve("easeOutQuint",    { type = "bezier", points = { {0.22, 1.00}, {0.36, 1.00} } })
hl.curve("easeOutQuart",    { type = "bezier", points = { {0.25, 1.00}, {0.50, 1.00} } })
hl.curve("easeInOutCubic",  { type = "bezier", points = { {0.65, 0.00}, {0.35, 1.00} } })
hl.curve("easeInOutSoft",   { type = "bezier", points = { {0.45, 0.00}, {0.20, 1.00} } })
hl.curve("glass",           { type = "bezier", points = { {0.16, 1.00}, {0.30, 1.00} } })
hl.curve("softFade",        { type = "bezier", points = { {0.40, 0.00}, {0.20, 1.00} } })
hl.curve("linear",          { type = "bezier", points = { {0.00, 0.00}, {1.00, 1.00} } })
hl.curve("CoolIn",          { type = "bezier", points = { {0.20, 0.90}, {0.28, 1.00} } })
hl.curve("CoolOut",         { type = "bezier", points = { {0.32, 0.00}, {0.18, 1.00} } })

hl.animation({ leaf = "global",        enabled = true, speed = 7.00, bezier = "default" })

hl.animation({ leaf = "border",        enabled = true, speed = 5.80, bezier = "easeOutQuart" })

hl.animation({ leaf = "windows",       enabled = true, speed = 5.40, bezier = "glass",          style = "slide" })
hl.animation({ leaf = "windowsIn",     enabled = true, speed = 5.20, bezier = "glass",          style = "popin 92%" })
hl.animation({ leaf = "windowsOut",    enabled = true, speed = 4.40, bezier = "easeInOutSoft",  style = "popin 96%" })

hl.animation({ leaf = "fade",          enabled = true, speed = 4.20, bezier = "softFade" })
hl.animation({ leaf = "fadeIn",        enabled = true, speed = 3.20, bezier = "softFade" })
hl.animation({ leaf = "fadeOut",       enabled = true, speed = 2.80, bezier = "easeInOutSoft" })

hl.animation({ leaf = "layers",        enabled = true, speed = 4.80, bezier = "glass" })
hl.animation({ leaf = "layersIn",      enabled = true, speed = 4.60, bezier = "glass",          style = "fade" })
hl.animation({ leaf = "layersOut",     enabled = true, speed = 3.20, bezier = "easeInOutSoft",  style = "fade" })

hl.animation({ leaf = "fadeLayersIn",  enabled = true, speed = 3.40, bezier = "softFade" })
hl.animation({ leaf = "fadeLayersOut", enabled = true, speed = 2.70, bezier = "easeInOutSoft" })

hl.animation({ leaf = "workspaces",    enabled = true, speed = 3.80, bezier = "CoolIn",  style = "slide" })
hl.animation({ leaf = "workspacesIn",  enabled = true, speed = 4.70, bezier = "CoolIn",  style = "slide" })
hl.animation({ leaf = "workspacesOut", enabled = true, speed = 4.30, bezier = "CoolOut", style = "slidefade 12%" })

hl.animation({ leaf = "zoomFactor",    enabled = true, speed = 5.20, bezier = "glass" })

-- Ref https://wiki.hypr.land/Configuring/Basics/Workspace-Rules/
-- "Smart gaps" / "No gaps when only"
-- uncomment all if you wish to use that.
-- hl.workspace_rule({ workspace = "w[tv1]", gaps_out = 0, gaps_in = 0 })
-- hl.workspace_rule({ workspace = "f[1]",   gaps_out = 0, gaps_in = 0 })
-- hl.window_rule({
--     name  = "no-gaps-wtv1",
--     match = { float = false, workspace = "w[tv1]" },
--     border_size = 0,
--     rounding    = 0,
-- })
-- hl.window_rule({
--     name  = "no-gaps-f1",
--     match = { float = false, workspace = "f[1]" },
--     border_size = 0,
--     rounding    = 0,
-- })

-- See https://wiki.hypr.land/Configuring/Layouts/Dwindle-Layout/ for more
hl.config({
    dwindle = {
        preserve_split = true, -- You probably want this
        smart_split = true
    },
})

-- See https://wiki.hypr.land/Configuring/Layouts/Master-Layout/ for more
hl.config({
    master = {
        new_status = "master",
        mfact = 0.55
    },
})

-- See https://wiki.hypr.land/Configuring/Layouts/Scrolling-Layout/ for more
hl.config({
    scrolling = {
        fullscreen_on_one_column = true,
    },
})

hl.config({
    misc = {
        force_default_wallpaper = -1, -- Set to 0 or 1 to disable the anime mascot wallpapers
        disable_hyprland_logo   = true, -- If true disables the random hyprland logo / anime girl background. :(
    },
})
