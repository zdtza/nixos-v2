-- Monitors for legion, loaded by hyprland.lua as require("host").
-- Home Manager links config/hypr/hosts/<hostname>.lua to ~/.config/hypr/host.lua.
return {
	-- Built-in laptop panel: the fallback output when nothing else is connected,
	-- and the one the lid switch turns off. nil on a host without one.
	internal_output = "eDP-1",

	monitors = {
		{
			output = "eDP-1",
			mode = "1920x1080@60",
			position = "0x0",
			scale = 1,
			workspaces = { 1, 2, 3 },
			-- Used instead when this is the only connected output.
			laptop_only_workspaces = { 1, 2, 3 },
		},
		{
			output = "DP-2",
			mode = "3440x1440@180.08Hz",
			position = "1920x0",
			scale = 1,
			workspaces = { 4, 5, 6, 7, 8, 9, 10 },
		},
	},
}
