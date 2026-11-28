-- Diagnostic symbols in the sign column. Plain `●` so it renders in any font.
-- Re-applied after tiny-inline-diagnostic to make sure it's not overridden.
local function apply_diag_config()
    vim.diagnostic.config({
        signs = false, -- end-of-line dot covers it; no need for sign column entry
        virtual_text = {
            prefix = "",
            spacing = 2,
            format = function()
                return "●"
            end, -- end-of-line indicator, no text
        },
        severity_sort = true,
    })
end
apply_diag_config()
vim.api.nvim_create_autocmd("User", { pattern = "TinyDiagnosticReady", callback = apply_diag_config })
vim.defer_fn(apply_diag_config, 100) -- belt + suspenders

-- Hide noisy "unused using directive" diagnostics from Roslyn locally —
-- equivalent to a per-user .editorconfig (which doesn't exist). Filters
-- both pull (`textDocument/diagnostic`) and push (`publishDiagnostics`).
-- Add codes here to silence more analyzers in nvim only.
local SILENCED_DIAG_CODES = {
    IDE0005 = true, -- Roslyn: Using directive is unnecessary
    CS8019 = true, -- C# compiler equivalent of the above
}

local function diag_code(d)
    local c = d.code
    if type(c) == "table" then
        c = c.value
    end
    return c
end

local function strip(diagnostics)
    if not diagnostics then
        return diagnostics
    end
    return vim.tbl_filter(function(d)
        return not SILENCED_DIAG_CODES[diag_code(d)]
    end, diagnostics)
end

local function wrap_handler(name)
    local orig = vim.lsp.handlers[name]
    if not orig then
        return
    end
    vim.lsp.handlers[name] = function(err, result, ctx, config)
        if result then
            result.diagnostics = strip(result.diagnostics) -- push protocol
            result.items = strip(result.items) -- pull protocol
        end
        return orig(err, result, ctx, config)
    end
end

wrap_handler("textDocument/publishDiagnostics")
wrap_handler("textDocument/diagnostic")

-- Mason — register the crashdummyy registry, which hosts the `roslyn` package
-- (the modern C# language server). roslyn.nvim is NOT used; the server is
-- started directly below (~L79-107). plugins/roslyn.lua is a commented stub.
require("mason").setup({
    registries = {
        "github:mason-org/mason-registry",
        "github:crashdummyy/mason-registry",
    },
})

-- mason-lspconfig handles standard LSPs that ship in the main registry.
-- C# does NOT go here — the Roslyn server is enabled/configured directly
-- below via vim.lsp.enable/vim.lsp.config (no roslyn.nvim).
require("mason-lspconfig").setup({
    ensure_installed = { "lua_ls", "bicep", "marksman", "jsonls", "yamlls" },
    automatic_installation = true,
})

-- Advertise blink.cmp's extended capabilities to every LSP BEFORE we enable
-- any server (previously this lived in blink.lua and raced with the Roslyn
-- attach). Servers attached after this point return richer completion items.
local ok_blink, blink = pcall(require, "blink.cmp")
if ok_blink then
    vim.lsp.config("*", { capabilities = blink.get_lsp_capabilities() })
end

vim.lsp.enable("roslyn_ls")
vim.lsp.enable("bicep")
vim.lsp.enable("marksman") -- markdown: doc symbols, link diagnostics, heading rename → link fixups

-- JSON / YAML with the SchemaStore catalog (package.json, tsconfig, GitHub
-- workflows, docker-compose, appsettings, ...). Files are matched to schemas
-- by filename, so validation + completion work without a `$schema` key.
-- yamlls' own built-in store is turned off so the two lists don't compete.
local ok_schema, schemastore = pcall(require, "schemastore")
if ok_schema then
    vim.lsp.config("jsonls", {
        settings = {
            json = {
                schemas = schemastore.json.schemas(),
                validate = { enable = true },
            },
        },
    })
    vim.lsp.config("yamlls", {
        settings = {
            yaml = {
                schemaStore = { enable = false, url = "" },
                schemas = schemastore.yaml.schemas(),
            },
        },
    })
end
vim.lsp.enable("jsonls")
vim.lsp.enable("yamlls")

vim.lsp.config("roslyn_ls", {
    filetypes = { "cs" }, -- Razor LSP stays off: current roslyn binary crashes on razor args (treesitter still highlights .razor)
    settings = {
        -- Decompile NuGet sources on go-to-def (instead of "no source available")
        ["csharp|inlay_hints"] = {
            csharp_enable_inlay_hints_for_implicit_object_creation = true,
            csharp_enable_inlay_hints_for_implicit_variable_types = true,
            csharp_enable_inlay_hints_for_lambda_parameter_types = true,
            csharp_enable_inlay_hints_for_types = true,
            dotnet_enable_inlay_hints_for_indexer_parameters = true,
            dotnet_enable_inlay_hints_for_literal_parameters = true,
            dotnet_enable_inlay_hints_for_object_creation_parameters = true,
            dotnet_enable_inlay_hints_for_other_parameters = true,
            dotnet_enable_inlay_hints_for_parameters = true,
        },
        ["csharp|symbol_search"] = { dotnet_search_reference_assemblies = true },
        ["csharp|code_lens"] = { dotnet_enable_references_code_lens = true },
        ["csharp|background_analysis"] = {
            dotnet_analyzer_diagnostics_scope = "openFiles",
            dotnet_compiler_diagnostics_scope = "openFiles",
        },
        ["navigation"] = {
            dotnet_navigate_to_decompiled_sources = true, -- the actual decompilation toggle
        },
    },
    -- Replaces lspconfig's on_attach. Upstream's BufWritePost/InsertLeave
    -- diagnostic refresh holds on to the client object and never removes itself,
    -- so after roslyn crashes or restarts, get_client_by_id() returns nil and
    -- every save throws "attempt to index a nil value". It also skips
    -- re-registering for the new client. This version clears and recreates the
    -- autocmd on each attach and deletes it once its client is gone.
    on_attach = function(client, bufnr)
        local group = vim.api.nvim_create_augroup("roslyn_ls_refresh", { clear = false })
        vim.api.nvim_clear_autocmds({ group = group, buffer = bufnr })
        vim.api.nvim_create_autocmd({ "BufWritePost", "InsertLeave" }, {
            group = group,
            buffer = bufnr,
            desc = "roslyn_ls: refresh diagnostics",
            callback = function()
                local c = vim.lsp.get_client_by_id(client.id)
                if not c then
                    return true -- client gone: drop this autocmd
                end
                for buf in pairs(c.attached_buffers) do
                    if vim.api.nvim_buf_is_loaded(buf) then
                        c:request(
                            "textDocument/diagnostic",
                            { textDocument = vim.lsp.util.make_text_document_params(buf) },
                            nil,
                            buf
                        )
                    end
                end
            end,
        })
    end,
})

-- LSP keymaps on attach (apply to every server, including Roslyn for .cs files)
vim.api.nvim_create_autocmd("LspAttach", {
    callback = function(args)
        local map = function(keys, fn, desc)
            vim.keymap.set("n", keys, fn, { buffer = args.buf, desc = desc })
        end
        map("gd", vim.lsp.buf.definition, "Go to definition")
        map("gr", vim.lsp.buf.references, "References")
        map("K", vim.lsp.buf.hover, "Hover")
        map("<leader>lr", vim.lsp.buf.rename, "Rename")
        -- tiny-code-action (diff-preview picker); plain vim.ui.select if it's missing
        vim.keymap.set({ "n", "x" }, "<leader>la", function()
            local ok, tca = pcall(require, "tiny-code-action")
            if ok then
                return tca.code_action()
            end
            vim.lsp.buf.code_action()
        end, { buffer = args.buf, desc = "Code action" })
        map("<leader>ld", vim.diagnostic.open_float, "Line diagnostics")
        map("<leader>lk", vim.lsp.buf.signature_help, "Signature help") -- <C-s> in insert mode does the same, but is XOFF in some terminals
        map("<leader>li", vim.lsp.buf.hover, "help") -- <C-s> in insert mode does the same, but is XOFF in some terminals
        map("<leader>lh", function()
            vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled({ bufnr = args.buf }), { bufnr = args.buf })
        end, "Toggle inlay hints")

        -- Restart the servers attached to this buffer. For Roslyn this is the only
        -- way to re-run project initialization: lspconfig sends solution/open from
        -- on_init, so a fresh client is what re-reads the .sln.
        map("<leader>lR", function()
            local names = vim.tbl_map(function(c)
                return c.name
            end, vim.lsp.get_clients({ bufnr = args.buf }))
            if #names == 0 then
                return vim.notify("No LSP client attached to this buffer.", vim.log.levels.WARN)
            end
            vim.notify("Restarting LSP: " .. table.concat(names, ", "), vim.log.levels.INFO)
            vim.cmd("lsp restart")
        end, "Restart LSP on this buffer")

        -- Auto-enable inlay hints if the server supports them
        local client = vim.lsp.get_client_by_id(args.data.client_id)
        if client and client.server_capabilities and client.server_capabilities.inlayHintProvider then
            vim.lsp.inlay_hint.enable(true, { bufnr = args.buf })
        end
    end,
})
