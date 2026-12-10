vim.pack.add({
	"https://github.com/nvim-neotest/nvim-nio",
	"https://github.com/nvim-neotest/neotest",
	"https://github.com/marilari88/neotest-vitest",
})

local neotest = require("neotest")

-- neotest-vitest uses the raw source title of `it.each` / `describe.each`
-- ("failureOf(%o) -> %s") both as the --testNamePattern and as the key to match
-- results, but vitest reports the expanded titles ("failureOf([Error]) -> failed").
-- So nothing matches and the tests are reported as failed. These wrappers treat
-- the printf placeholders (%s %d %i %f %j %o %O %#) and $var interpolations as
-- wildcards.
local PLACEHOLDER = "%%[sdifjoO#]"
local INTERP = "%$[%w_%.]+"

local function has_placeholder(s)
	return s:find(PLACEHOLDER) ~= nil or s:find(INTERP) ~= nil
end

-- Lua pattern that matches a position id after vitest has expanded its titles.
local function id_pattern(id)
	local marked = id:gsub(PLACEHOLDER, "\0"):gsub(INTERP, "\0")
	local escaped = marked:gsub("[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0")
	return "^" .. escaped:gsub("%z", ".-") .. "$"
end

local function vitest_adapter()
	local adapter = require("neotest-vitest")({})
	local build_spec, results = adapter.build_spec, adapter.results

	adapter.build_spec = function(args)
		local spec = build_spec(args)
		if not spec then
			return spec
		end
		for i, arg in ipairs(spec.command) do
			local pattern = arg:match("^%-%-testNamePattern=(.*)$")
			if pattern then
				-- the adapter has escaped `$` to `\$` by now
				pattern = pattern:gsub(PLACEHOLDER, "[\\s\\S]+?"):gsub("\\%$[%w_%.]+", "[\\s\\S]+?")
				spec.command[i] = "--testNamePattern=" .. pattern
			end
		end
		return spec
	end

	adapter.results = function(spec, result, tree)
		local res = results(spec, result, tree)
		if not tree then
			return res
		end
		for _, pos in tree:iter() do
			if pos.type == "test" and not res[pos.id] and has_placeholder(pos.id) then
				local pat = id_pattern(pos.id)
				local merged
				for key, r in pairs(res) do
					if key ~= pos.id and key:match(pat) then
						merged = merged or { status = "skipped", short = "", errors = {}, output = r.output }
						if r.status == "failed" then
							merged.status = "failed"
						elseif r.status == "passed" and merged.status ~= "failed" then
							merged.status = "passed"
						end
						merged.short = merged.short .. r.short .. "\n"
						vim.list_extend(merged.errors, r.errors or {})
					end
				end
				if merged then
					res[pos.id] = merged
				end
			end
		end
		return res
	end

	return adapter
end

neotest.setup({
	adapters = {
		vitest_adapter(),
	},
})

local k = vim.keymap
k.set("n", "<leader>tt", function() neotest.run.run() end, { desc = "Run nearest test" })
k.set("n", "<leader>tf", function() neotest.run.run(vim.fn.expand("%")) end, { desc = "Run tests in file" })
k.set("n", "<leader>tl", function() neotest.run.run_last() end, { desc = "Re-run last test" })
k.set("n", "<leader>tw", function() neotest.watch.toggle(vim.fn.expand("%")) end, { desc = "Toggle watch for file" })
k.set("n", "<leader>ts", function() neotest.summary.toggle() end, { desc = "Toggle test summary" })
k.set("n", "<leader>to", function() neotest.output.open({ enter = true }) end, { desc = "Open test output" })
k.set("n", "<leader>tp", function() neotest.output_panel.toggle() end, { desc = "Toggle test output panel" })
