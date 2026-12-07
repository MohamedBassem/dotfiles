-- General pane and clipboard actions bound in keymaps.lua.

local utils = require("utils")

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
			layout = { block = { flavor = utils.shell, options = { cwd = utils.current_path(ctx) } } },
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
		if utils.is_vim(ctx) then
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
		rex.block.call(utils.terminal, "write", { block_id = ctx.block_id, data = r.stdout })
	end,
})

rex.action({
	name = "popup_shell",
	title = "Popup Shell",
	run = function(ctx)
		local _, err = rex.session.new_layer({
			bounds = { 0.1, 0.1, 0.8, 0.8 },
			focus = true,
			layout = { block = { flavor = utils.shell, options = { cwd = utils.current_path(ctx) } } },
		})
		if err ~= nil then
			error(err, 0)
		end
	end,
})
