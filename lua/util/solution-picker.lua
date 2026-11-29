-- Floating picker for .sln/.slnx files (used by <leader>tl in plugins/neotest.lua).
-- Plain nvim_open_win + extmarks, no picker plugin: rounded border, title/footer,
-- one row per solution: number, active marker, icon, bold name, dimmed folder.
-- Keys: j/k move, <CR> pick, 1-9 pick directly, q/<Esc> close.
local M = {}

local ns = vim.api.nvim_create_namespace("solution_picker")

local function set_hl()
    local hl = function(name, opts)
        opts.default = true
        vim.api.nvim_set_hl(0, name, opts)
    end
    hl("SolutionPickerIndex", { link = "LineNr" })
    hl("SolutionPickerActive", { link = "DiagnosticOk" })
    hl("SolutionPickerIcon", { link = "Special" })
    hl("SolutionPickerName", { link = "Title" })
    hl("SolutionPickerDir", { link = "Comment" })
    hl("SolutionPickerExt", { link = "NonText" })
end

local ICON = "󰘐 "
local ACTIVE = "●"

---@param paths string[] absolute solution paths
---@param opts { base: string, active_dir?: string, title?: string, on_choice: fun(path: string) }
function M.open(paths, opts)
    set_hl()
    local base = opts.base

    local items, name_w, dir_w = {}, 0, 0
    for i, path in ipairs(paths) do
        local file = vim.fs.basename(path)
        local name, ext = file:match("^(.*)(%.slnx?)$")
        local dir = vim.fs.dirname(path)
        local rel = dir == base and "./" or dir:sub(#base + 2) .. "/"
        items[i] = { path = path, name = name, ext = ext, rel = rel, active = dir == opts.active_dir }
        name_w = math.max(name_w, vim.fn.strdisplaywidth(name .. ext))
        dir_w = math.max(dir_w, vim.fn.strdisplaywidth(rel))
    end

    local lines, marks = {}, {}
    for i, it in ipairs(items) do
        local idx = i <= 9 and tostring(i) or " "
        local pre = string.format(" %s  %s  ", idx, it.active and ACTIVE or " ")
        local name_col = #pre + #ICON
        local pad = string.rep(" ", name_w - vim.fn.strdisplaywidth(it.name .. it.ext) + 3)
        local line = pre .. ICON .. it.name .. it.ext .. pad .. it.rel .. " "
        lines[i] = line
        marks[i] = {
            { 1, 2, "SolutionPickerIndex" },
            { 4, 4 + #ACTIVE, "SolutionPickerActive" },
            { #pre, name_col, "SolutionPickerIcon" },
            { name_col, name_col + #it.name, "SolutionPickerName" },
            { name_col + #it.name, name_col + #it.name + #it.ext, "SolutionPickerExt" },
            { name_col + #it.name + #it.ext + #pad, #line, "SolutionPickerDir" },
        }
    end

    local buf = vim.api.nvim_create_buf(false, true)
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
    for i, row in ipairs(marks) do
        for _, m in ipairs(row) do
            vim.api.nvim_buf_set_extmark(buf, ns, i - 1, m[1], { end_col = m[2], hl_group = m[3] })
        end
    end
    vim.bo[buf].modifiable = false
    vim.bo[buf].bufhidden = "wipe"
    vim.bo[buf].filetype = "solution-picker"

    local title = " 󰙨 " .. (opts.title or "Test solution") .. " "
    local footer = " <CR> select · 1-9 jump · q close "
    local content_w = 0
    for _, l in ipairs(lines) do
        content_w = math.max(content_w, vim.fn.strdisplaywidth(l))
    end
    local width = math.min(math.max(content_w, vim.fn.strdisplaywidth(footer) + 2, vim.fn.strdisplaywidth(title) + 4), vim.o.columns - 4)
    local height = math.min(#lines, math.max(vim.o.lines - 8, 3))

    local win = vim.api.nvim_open_win(buf, true, {
        relative = "editor",
        width = width,
        height = height,
        row = math.floor((vim.o.lines - height) / 2) - 1,
        col = math.floor((vim.o.columns - width) / 2),
        style = "minimal",
        border = "rounded",
        title = title,
        title_pos = "center",
        footer = footer,
        footer_pos = "center",
    })
    vim.wo[win].cursorline = true
    vim.wo[win].winhighlight = "NormalFloat:NormalFloat,FloatBorder:FloatBorder,FloatTitle:Title,CursorLine:Visual"

    local start = 1
    for i, it in ipairs(items) do
        if it.active then
            start = i
        end
    end
    vim.api.nvim_win_set_cursor(win, { start, 0 })

    local closed = false
    local function close()
        if closed then
            return
        end
        closed = true
        if vim.api.nvim_win_is_valid(win) then
            vim.api.nvim_win_close(win, true)
        end
    end
    local function choose(i)
        local it = items[i]
        close()
        if it then
            opts.on_choice(it.path)
        end
    end

    local map = function(lhs, fn)
        vim.keymap.set("n", lhs, fn, { buffer = buf, nowait = true, silent = true })
    end
    map("<CR>", function()
        choose(vim.api.nvim_win_get_cursor(win)[1])
    end)
    map("q", close)
    map("<Esc>", close)
    for i = 1, math.min(#items, 9) do
        map(tostring(i), function()
            choose(i)
        end)
    end
    -- Keep the cursor in column 0 so the cursorline is the only "cursor".
    vim.api.nvim_create_autocmd("CursorMoved", {
        buffer = buf,
        callback = function()
            local row = vim.api.nvim_win_get_cursor(win)[1]
            vim.api.nvim_win_set_cursor(win, { row, 0 })
        end,
    })
    vim.api.nvim_create_autocmd("WinLeave", { buffer = buf, once = true, callback = close })
end

return M
