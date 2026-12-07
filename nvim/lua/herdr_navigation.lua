local M = {}

local directions = {
	h = "left",
	j = "down",
	k = "up",
	l = "right",
}

local function focus_herdr(direction)
	if vim.env.HERDR_ENV ~= "1" then
		return
	end

	local herdr = vim.env.HERDR_BIN_PATH
	if not herdr or herdr == "" then
		herdr = vim.fn.exepath("herdr")
	end
	if herdr == "" then
		return
	end

	local command = { herdr, "pane", "focus", "--direction", direction }
	local pane = vim.env.HERDR_PANE_ID
	if pane and pane ~= "" then
		vim.list_extend(command, { "--pane", pane })
	else
		table.insert(command, "--current")
	end

	-- Do not block Neovim while Herdr updates the outer layout.
	vim.system(command, { text = true }, function() end)
end

-- Rex's `navigate` action (rex/init.lua) sends <C-w>{h,j,k,l} into Neovim; at
-- the outermost window we hand focus back to Rex. A block ID also names its
-- session, so -s keeps the move in the session this Neovim runs in.
local function focus_rex(direction)
	local block = vim.env.REX_BLOCK
	if not block or block == "" then
		return
	end

	local rex = vim.fn.exepath("rex")
	if rex == "" and vim.env.REX_BIN_DIR then
		rex = vim.env.REX_BIN_DIR .. "/rex"
	end
	if vim.fn.executable(rex) ~= 1 then
		return
	end

	vim.system({ rex, "focus", "-s", block, direction }, { text = true }, function() end)
end

function M.navigate(key)
	local direction = directions[key]
	if not direction then
		error("unknown navigation key: " .. tostring(key))
	end

	local current = vim.api.nvim_get_current_win()
	local neighbor = vim.fn.win_getid(vim.fn.winnr(key))

	if neighbor ~= 0 and neighbor ~= current and vim.api.nvim_win_is_valid(neighbor) then
		vim.api.nvim_set_current_win(neighbor)
		return
	end

	focus_herdr(direction)
	focus_rex(direction)
end

function M.setup()
	for key, direction in pairs(directions) do
		vim.keymap.set("n", "<C-w>" .. key, function()
			M.navigate(key)
		end, {
			desc = "Navigate " .. direction .. " across Neovim/Herdr/Rex",
			silent = true,
		})
		vim.keymap.set(
			"t",
			"<C-w>" .. key,
			string.format([[<C-\><C-n><Cmd>lua require("herdr_navigation").navigate("%s")<CR>]], key),
			{
				desc = "Navigate " .. direction .. " across Neovim/Herdr/Rex",
				silent = true,
			}
		)
	end
end

return M
