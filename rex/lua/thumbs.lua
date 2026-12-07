local utils = require("utils")

-- Thumbs: Vimium-style hints over the visible text of the focused pane, the
-- same tmux-thumbs matcher the tmux and herdr setups use. Like the float
-- overlay of rex-fingers, the picker runs in a floating layer laid exactly over
-- the source pane, so the hints sit on the text they label and no pane resizes.
-- thumbs/picker.sh captures the pane, copies the pick with OSC 52, and pastes
-- it back into the pane on an uppercase hint or a multi-select.
--
-- The picker runs on the server that owns the session, which may be a remote
-- host with a different $HOME, so its path is resolved there rather than from
-- this client's environment.
local thumbs_command = 'exec bash "$HOME/.config/rex/thumbs/picker.sh" "$@"'
local thumbs_label = "thumbs"

local function find_rect(node, block_id)
	if not node then
		return nil
	end
	if node.block_id == block_id then
		return node.rect
	end
	if node.split then
		return find_rect(node.split.before, block_id) or find_rect(node.split.after, block_id)
	end
end

-- The window holding the block, the block's rectangle as fractions of that
-- window (the form new_layer takes), and the block's label.
local function block_geometry(block_id)
	local view, err = rex.session.view()
	if view == nil then
		error(err, 0)
	end
	for _, window in ipairs(view.windows or {}) do
		for _, layer in ipairs(window.layers or {}) do
			local rect = find_rect(layer.layout, block_id)
			if rect then
				local label
				for _, block in ipairs(layer.blocks or {}) do
					if block.block_id == block_id then
						label = block.label
					end
				end
				if window.zoomed_block_id == block_id then
					rect = { 0, 0, 1, 1 }
				end
				return window.window_id, rect, label
			end
		end
	end
end

rex.action({
	name = "thumbs",
	title = "Thumbs: Pick Visible Text",
	keywords = "copy hint fingers",
	run = function(ctx)
		local window_id, rect, label = block_geometry(ctx.block_id)
		if rect == nil then
			error("thumbs: the focused block isn't in this session's view", 0)
		end
		-- Already picking: the picker handles its own keys.
		if label == thumbs_label then
			return
		end
		local size, err = rex.block.call(utils.terminal, "size", { block_id = ctx.block_id })
		if size == nil then
			error(err, 0)
		end
		local _, lerr = rex.session.new_layer({
			window_id = window_id,
			bounds = rect,
			focus = true,
			layout = {
				block = {
					flavor = utils.shell,
					label = thumbs_label,
					options = {
						command = { "sh", "-c", thumbs_command, "thumbs", ctx.session_id, ctx.block_id, tostring(size.rows) },
						size = { columns = size.columns, rows = size.rows },
					},
				},
			},
		})
		if lerr ~= nil then
			error(lerr, 0)
		end
	end,
})
