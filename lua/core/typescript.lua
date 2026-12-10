-- Decides per project which TypeScript LSP to use:
--   TypeScript >= 7 (native, `tsc --lsp`)  -> lsp/tsc.lua
--   anything else (TS <= 6 / no local TS)   -> lsp/ts_ls.lua (typescript-language-server)
local M = {}

local cache = {} ---@type table<string, { server: "tsc"|"ts_ls", bin?: string }>

local function read_version(pkg_json)
	local f = io.open(pkg_json, "r")
	if not f then
		return nil
	end
	local ok, data = pcall(vim.json.decode, f:read("*a"))
	f:close()
	return ok and data and vim.version.parse(data.version or "") or nil
end

local function bin_version(bin)
	if vim.fn.executable(bin) ~= 1 then
		return nil
	end
	local out = vim.system({ bin, "--version" }, { text = true }):wait()
	return out.code == 0 and vim.version.parse(out.stdout or "") or nil
end

--- Same root logic for both servers so they agree on the project.
---@return string|nil root, nil if this is a deno project
function M.root(bufnr)
	local markers = { "package-lock.json", "yarn.lock", "pnpm-lock.yaml", "bun.lockb", "bun.lock" }
	markers = vim.fn.has("nvim-0.11.3") == 1 and { markers, { ".git" } } or vim.list_extend(markers, { ".git" })

	local project_root = vim.fs.root(bufnr, markers)
	local deno_root = vim.fs.root(bufnr, { "deno.json", "deno.jsonc" })
	local deno_lock_root = vim.fs.root(bufnr, { "deno.lock" })
	if deno_lock_root and (not project_root or #deno_lock_root > #project_root) then
		return nil
	end
	if deno_root and (not project_root or #deno_root >= #project_root) then
		return nil
	end
	return project_root or vim.fn.getcwd()
end

---@param root string
---@return { server: "tsc"|"ts_ls", bin?: string }
function M.detect(root)
	if cache[root] then
		return cache[root]
	end

	local nm = vim.fs.joinpath(root, "node_modules")
	local result

	-- 1. Project-local `typescript` decides if present.
	local local_ver = read_version(vim.fs.joinpath(nm, "typescript", "package.json"))
	if local_ver then
		if local_ver.major >= 7 then
			result = { server = "tsc", bin = vim.fs.joinpath(nm, ".bin", "tsc") }
		else
			result = { server = "ts_ls" }
		end
	-- 2. Project uses the native preview package (tsgo) without `typescript`.
	elseif vim.fn.executable(vim.fs.joinpath(nm, ".bin", "tsgo")) == 1 then
		result = { server = "tsc", bin = vim.fs.joinpath(nm, ".bin", "tsgo") }
	else
		-- 3. No local TS: use a global TS 7 if one exists, else ts_ls's bundled TS.
		for _, bin in ipairs({ "tsgo", "tsc" }) do
			local v = bin_version(bin)
			if v and v.major >= 7 then
				result = { server = "tsc", bin = bin }
				break
			end
		end
		result = result or { server = "ts_ls" }
	end

	cache[root] = result
	return result
end

return M
