-- Rex config, mirroring the key bindings in ../tmux/tmux.conf.
-- Reload with `rex config reload` (or prefix r) and inspect with `rex keymap`.

local terminal = "com.superlogical.terminal"
local shell = "com.superlogical.terminal.shell"

-- The working directory of the focused terminal's foreground process, like
-- tmux's #{pane_current_path}.
local function current_path(ctx)
	local p = rex.block.call(terminal, "process", { block_id = ctx.block_id })
	if p and p.foreground and p.foreground.cwd then
		return p.foreground.cwd
	end
	local pwd = rex.block.call(terminal, "pwd", { block_id = ctx.block_id })
	return pwd and pwd.path
end

-- Same Vim family the tmux and herdr navigation match.
local function is_vim(ctx)
	local p = rex.block.call(terminal, "process", { block_id = ctx.block_id })
	local fg = p and p.foreground
	if not fg then
		return false
	end
	for _, name in ipairs({ fg.name, fg.argv0 }) do
		name = (name or ""):lower():gsub("^.*/", "")
		for _, pattern in ipairs({ "^g?view$", "^g?l?n?vim?x?$", "^g?l?n?vim?x?diff$" }) do
			if name:match(pattern) then
				return true
			end
		end
	end
	return false
end

rex.action({
	name = "split_here",
	title = "Split Pane in Current Directory",
	args = { direction = "string" },
	run = function(ctx, args)
		local _, err = rex.session.new_split({
			anchor_id = ctx.block_id,
			direction = args.direction,
			side = "after",
			focus = true,
			layout = { block = { flavor = shell, options = { cwd = current_path(ctx) } } },
		})
		if err ~= nil then
			error(err, 0)
		end
	end,
})

-- Vim-aware pane navigation: inside Neovim send its native <C-w>{h,j,k,l},
-- otherwise move focus between Rex panes.
local vim_keys = { left = "h", down = "j", up = "k", right = "l" }
rex.action({
	name = "navigate",
	title = "Navigate Pane (Neovim aware)",
	args = { direction = "string" },
	run = function(ctx, args)
		if is_vim(ctx) then
			rex.client.queue("pane.send_key", { key = "ctrl+w" })
			rex.client.queue("pane.send_key", { key = vim_keys[args.direction] })
		else
			rex.client.queue("pane.focus", { direction = args.direction })
		end
	end,
})

rex.action({
	name = "paste_clipboard",
	title = "Paste Clipboard",
	run = function(ctx)
		local r, err = rex.exec({ os.getenv("HOME") .. "/.local/bin/tmux-paste" })
		if r == nil then
			error(err, 0)
		end
		if not r.ok then
			error(r.stderr, 0)
		end
		rex.block.call(terminal, "write", { block_id = ctx.block_id, data = r.stdout })
	end,
})

rex.action({
	name = "popup_shell",
	title = "Popup Shell",
	run = function(ctx)
		local _, err = rex.session.new_layer({
			bounds = { 0.1, 0.1, 0.8, 0.8 },
			focus = true,
			layout = { block = { flavor = shell, options = { cwd = current_path(ctx) } } },
		})
		if err ~= nil then
			error(err, 0)
		end
	end,
})

-- Prefix: Ctrl+B, pressed twice sends a literal Ctrl+B.
rex.bind("ctrl+b>ctrl+b", "pane.send_key", { key = "ctrl+b" })

rex.bind("ctrl+b>r", "client.config.reload")

-- Paste
rex.bind("ctrl+b>ctrl+p", "paste_clipboard")
rex.bind("ctrl+b>]", "paste_clipboard")

-- Tabs (tmux windows)
rex.bind("ctrl+b>c", "client.tab.new")
rex.bind("ctrl+b>n", "client.tab.next")
rex.bind("ctrl+b>p", "client.tab.previous")
rex.bind("ctrl+b>ctrl+l", "client.tab.next")
rex.bind("ctrl+b>ctrl+h", "client.tab.previous")
rex.bind("ctrl+b>,", "client.tab.rename")
rex.bind("ctrl+b>shift+7", "client.tab.close") -- &
for i = 1, 9 do
	rex.bind("ctrl+b>" .. i, "client.tab.goto", { index = i })
end

-- Splits, Vim style plus the swapped " and % from tmux.conf.
rex.bind("ctrl+b>v", "split_here", { direction = "horizontal" })
rex.bind("ctrl+b>shift+'", "split_here", { direction = "horizontal" }) -- "
rex.bind("ctrl+b>-", "split_here", { direction = "vertical" })
rex.bind("ctrl+b>shift+5", "split_here", { direction = "vertical" }) -- %

-- Panes
rex.bind("ctrl+b>h", "navigate", { direction = "left" })
rex.bind("ctrl+b>j", "navigate", { direction = "down" })
rex.bind("ctrl+b>k", "navigate", { direction = "up" })
rex.bind("ctrl+b>l", "navigate", { direction = "right" })
rex.bind("ctrl+b>o", "pane.focus_next")
rex.bind("ctrl+b>z", "pane.zoom")
rex.bind("ctrl+b>x", "pane.close")

-- Sessions (closest thing to the tmux-sessionizer picker on prefix f)
rex.bind("ctrl+b>f", "session.switch")
rex.bind("ctrl+b>s", "session.switch")
rex.bind("ctrl+b>shift+4", "session.rename") -- $

rex.bind("ctrl+b>\\", "popup_shell")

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
