vim.api.nvim_create_autocmd("LspAttach", {
	desc = "LSP actions",
	callback = function(event)
		local client = vim.lsp.get_client_by_id(event.data.client_id)
		local bufnr = event.buf

		local map = function(keys, func, desc)
			vim.keymap.set("n", keys, func, { buffer = bufnr, desc = "LSP: " .. desc })
		end

		-- Jump to the definition of the word under your cursor.
		--  This is where a variable was first declared, or where a function is defined, etc.
		--  To jump back, press <C-t>.
		map("gd", function()
			Snacks.picker.lsp_definitions()
		end, "[G]oto [D]efinition")

		-- Find references for the word under your cursor.
		map("gr", function()
			Snacks.picker.lsp_references()
		end, "[G]oto [R]eferences")

		-- Jump to the implementation of the word under your cursor.
		--  Useful when your language has ways of declaring types without an actual implementation.
		map("gI", function()
			Snacks.picker.lsp_implementations()
		end, "[G]oto [I]mplementation")

		-- Jump to the type of the word under your cursor.
		--  Useful when you're not sure what type a variable is and you want to see
		--  the definition of its *type*, not where it was *defined*.
		map("gY", function()
			Snacks.picker.lsp_type_definitions()
		end, "Type [D]efinition")
		
		-- Incoming/outgoing calls
		map("gai", function()
			Snacks.picker.lsp_incoming_calls()
		end, "LSP Incoming Calls")
		
		map("gao", function()
			Snacks.picker.lsp_outgoing_calls()
		end, "LSP Outgoing Calls")

		-- LSP symbols
		map("<leader>ss", function()
			Snacks.picker.lsp_symbols()
		end, "LSP Symbols")
		
		map("<leader>sS", function()
			Snacks.picker.lsp_workspace_symbols()
		end, "LSP Workspace Symbols")

		-- Opens a popup that displays documentation about the word under your cursor
		--  See `:help K` for why this keymap.
		map("K", vim.lsp.buf.hover, "Hover Documentation")

		-- WARN: This is not Goto Definition, this is Goto Declaration.
		--  For example, in C this would take you to the header.
		map("gD", vim.lsp.buf.declaration, "[G]oto [D]eclaration")

		-- Jump to diagnostic
		map("gl", vim.diagnostic.open_float, "Open diagnostic float")

		-- Signature Help
		map("gs", vim.lsp.buf.signature_help, "Signature [H]elp")

		vim.keymap.set("n", "<leader>rn", vim.lsp.buf.rename, { buffer = bufnr, desc = "Rename" })

		if client then
			client.server_capabilities.semanticTokensProvider = nil
		end

		-- Keep inlay hints opt-in per buffer.
		if client and client:supports_method(vim.lsp.protocol.Methods.textDocument_inlayHint) then
			map("<leader>uh", function()
				local enabled = vim.lsp.inlay_hint.is_enabled({ bufnr = bufnr })
				vim.lsp.inlay_hint.enable(not enabled, { bufnr = bufnr })
			end, "Toggle Inlay [H]ints")
		end

		-- Inline (ghost text) completions, e.g. from Copilot.
		if client and client:supports_method(vim.lsp.protocol.Methods.textDocument_inlineCompletion, bufnr) then
			vim.lsp.inline_completion.enable(true, { bufnr = bufnr })
			vim.keymap.set("i", "<C-J>", function()
				if not vim.lsp.inline_completion.get() then
					return "<C-J>"
				end
			end, { buffer = bufnr, expr = true, desc = "LSP: Accept inline completion" })
		end

		-- Prefer LSP folding if client supports it
		if client and client:supports_method("textDocument/foldingRange") then
			local win = vim.api.nvim_get_current_win()
			vim.wo[win][0].foldexpr = "v:lua.vim.lsp.foldexpr()"
		end
	end,
})

vim.diagnostic.config({
	severity_sort = true,
	signs = {
		text = {
			[vim.diagnostic.severity.ERROR] = "✘",
			[vim.diagnostic.severity.WARN] = "▲",
			[vim.diagnostic.severity.INFO] = "",
			[vim.diagnostic.severity.HINT] = "󰌵",
		},
	},
	virtual_text = true,
})

-- Enable the LSPs here
vim.lsp.enable('lua_ls')
vim.lsp.enable('tailwindcss')
vim.lsp.enable('copilot')
