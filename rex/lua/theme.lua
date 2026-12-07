-- Theme: the same Catppuccin Mocha Ghostty uses (themes/ holds Ghostty's theme
-- file). Run "Import Catppuccin Mocha" from the palette once per machine;
-- Rex keeps the imported theme in its own settings.
rex.action({
	name = "theme_catppuccin",
	title = "Import Catppuccin Mocha",
	keywords = "theme ghostty catppuccin",
	run = function()
		rex.client.queue("client.theme.import", {
			path = os.getenv("HOME") .. "/.config/rex/themes/catppuccin-mocha",
		})
	end,
})
