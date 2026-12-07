-- Shared helpers for the rest of the config.

local M = {}

M.terminal = "com.superlogical.terminal"
M.shell = "com.superlogical.terminal.shell"

-- The working directory of the focused terminal's foreground process, like
-- tmux's #{pane_current_path}.
function M.current_path(ctx)
	local p = rex.block.call(M.terminal, "process", { block_id = ctx.block_id })
	if p and p.foreground and p.foreground.cwd then
		return p.foreground.cwd
	end
	local pwd = rex.block.call(M.terminal, "pwd", { block_id = ctx.block_id })
	return pwd and pwd.path
end

-- Same Vim family the tmux and herdr navigation match.
function M.is_vim(ctx)
	local p = rex.block.call(M.terminal, "process", { block_id = ctx.block_id })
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

return M
