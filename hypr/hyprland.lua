-- Hyprland config (migrated from hyprland.conf → hyprland.lua)
-- Refer to the wiki for more information.
-- https://wiki.hypr.land/Configuring/

-- NOTE: Lua uses require() instead of source =
-- Path relatif dari ~/.config/hypr/

-- Monitors
require("modules/monitors")

-- My Programs
require("modules/programs")

-- Auto Start
require("modules/autostart")

-- Environment Variables
require("modules/env")

-- Permissions
require("modules/permissions")

-- Looks & Feels
require("modules/variables")

-- Input
require("modules/input")

-- Keybindings
require("modules/keybinds")

-- Windows & Workspaces
require("modules/rules")