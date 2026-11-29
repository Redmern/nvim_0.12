-- neotest + neotest-vstest. Runs individual xUnit / nUnit / MSTest tests.
-- Replaced neotest-dotnet: its solution root only matched *.sln (not *.slnx),
-- yielding zero specs and a nil-index crash in its DAP path.
-- Must be set before require("neotest-vstest").
vim.g.neotest_vstest = {
    -- passed straight to nvim-dap; "netcoredbg" adapter defined in dap.lua
    dap_settings = { type = "netcoredbg", justMyCode = false },
    -- When a solution is found above the root, use it. Without this,
    -- neotest-vstest falls back to roslyn.nvim's selected solution, which can
    -- be a different repo/lab than the file you are in.
    solution_selector = function(solutions)
        return solutions[1]
    end,
}

-- Follow the solution of the current file.
-- neotest-vstest caches the first solution it finds for the whole session, so
-- in a folder with many solutions (e.g. one per lab) it sticks to one of them
-- and other solutions' tests are "not found". Fix: one fresh adapter instance
-- per solution folder, routed by path, and switch the tab's cwd to the
-- solution folder of the .cs file you enter (neotest adds a root on DirChanged).
local vstest = require("neotest-vstest")

local function solution_dir(path)
    if not path or path == "" then
        return nil
    end
    return vim.fs.root(path, function(name)
        return name:match("%.slnx?$") ~= nil
    end)
end

local instances = {}
local function instance_for(path)
    local key = solution_dir(path) or "default"
    if not instances[key] then
        instances[key] = vstest({})
    end
    return instances[key]
end

local adapter = { name = "neotest-vstest" }
function adapter.root(dir)
    return instance_for(dir).root(dir)
end
function adapter.filter_dir(name, rel_path, root)
    return instance_for(root).filter_dir(name, rel_path, root)
end
function adapter.is_test_file(file_path)
    return instance_for(file_path).is_test_file(file_path)
end
function adapter.discover_positions(path)
    return instance_for(path).discover_positions(path)
end
function adapter.build_spec(args)
    local inst = instance_for(args.tree and args.tree:data().path)
    local spec = inst.build_spec(args)
    if type(spec) == "table" and spec.context then
        spec.context.__vstest_instance = inst
    end
    return spec
end
function adapter.results(spec, result, tree)
    local inst = spec.context and spec.context.__vstest_instance
        or instance_for(tree and tree:data().path)
    return inst.results(spec, result, tree)
end

vim.api.nvim_create_autocmd("BufEnter", {
    group = vim.api.nvim_create_augroup("NeotestFollowSolution", { clear = true }),
    pattern = { "*.cs", "*.csproj" },
    -- nested: the :tcd below must fire DirChanged, which is how neotest
    -- learns about the new root (autocmds don't fire autocmds otherwise).
    nested = true,
    callback = function(ev)
        local dir = solution_dir(vim.api.nvim_buf_get_name(ev.buf))
        if dir and dir ~= vim.fn.getcwd() then
            vim.cmd.tcd(vim.fn.fnameescape(dir))
        end
    end,
})

-- Solution picker: list every .sln/.slnx in the repo and switch to one.
local start_cwd = vim.fn.getcwd()
local function pick_solution()
    local base = vim.fs.root(vim.fn.getcwd(), ".git") or start_cwd
    local found = vim.fs.find(function(name, path)
        return name:match("%.slnx?$") ~= nil
            and not path:match("/%.")
            and not path:match("/bin/") and not path:match("/obj/")
            and not path:match("/node_modules/")
    end, { path = base, type = "file", limit = math.huge })
    if #found == 0 then
        vim.notify("No .sln/.slnx under " .. base, vim.log.levels.WARN)
        return
    end
    table.sort(found)
    require("util.solution-picker").open(found, {
        base = base,
        active_dir = vim.fn.getcwd(),
        title = "Test solution",
        on_choice = function(choice)
            vim.cmd.tcd(vim.fn.fnameescape(vim.fs.dirname(choice)))
            vim.notify("Tests: " .. choice:sub(#base + 2))
        end,
    })
end

require("neotest").setup({
    adapters = { adapter },
    output = { open_on_run = true },
    quickfix = { enabled = false },
})

local nt = function()
    return require("neotest")
end
vim.keymap.set("n", "<leader>tt", function()
    nt().run.run(vim.fn.expand("%"))
end, { desc = "Test file" })
vim.keymap.set("n", "<leader>tn", function()
    nt().run.run()
end, { desc = "Test nearest" })
vim.keymap.set("n", "<leader>td", function()
    nt().run.run({ strategy = "dap" })
end, { desc = "Debug nearest test" })
vim.keymap.set("n", "<leader>ts", function()
    nt().summary.toggle()
end, { desc = "Test summary" })
vim.keymap.set("n", "<leader>to", function()
    nt().output.open({ enter = true })
end, { desc = "Test output" })
vim.keymap.set("n", "<leader>tl", pick_solution, { desc = "Pick test solution" })
vim.keymap.set("n", "<leader>tS", function()
    nt().run.stop()
end, { desc = "Stop test" })

require("which-key").add({ { "<leader>t", group = "Test", icon = { icon = "󰙨", color = "green" } } })
