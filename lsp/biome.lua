return {
	cmd = { "biome", "lsp-proxy" },
	filetypes = {
		"javascript",
		"javascriptreact",
		"typescript",
		"typescriptreact",
		"json",
		"jsonc",
		"css",
		"graphql",
		"astro",
		"svelte",
		"vue",
	},
	-- Only start in projects that actually use biome
	root_dir = function(bufnr, on_dir)
		local root = vim.fs.root(bufnr, { "biome.json", "biome.jsonc" })
		if root then
			on_dir(root)
		end
	end,
}
