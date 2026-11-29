-- Plugin specs. Single source of truth for what gets cloned by vim.pack.
-- Each plugin's setup lives in lua/plugins/<name>.lua; this file just lists
-- repositories.
return {
    -- Themes (active one is picked by Omarchy sync in lua/config/autocmds.lua)
    { src = "https://github.com/catppuccin/nvim", name = "catppuccin" },
    { src = "https://github.com/folke/tokyonight.nvim" },
    { src = "https://github.com/rebelot/kanagawa.nvim" },
    { src = "https://github.com/rose-pine/neovim", name = "rose-pine" },
    { src = "https://github.com/ellisonleao/gruvbox.nvim" },
    { src = "https://github.com/sainnhe/everforest" },
    { src = "https://github.com/shaunsingh/nord.nvim" },
    { src = "https://github.com/Mofiqul/dracula.nvim" },
    { src = "https://github.com/loctvl842/monokai-pro.nvim", name = "monokai-pro" },

    -- File explorer (buffer-as-directory) + traditional sidebar tree
    { src = "https://github.com/stevearc/oil.nvim" },
    { src = "https://github.com/nvim-neo-tree/neo-tree.nvim" },

    { src = "https://github.com/folke/which-key.nvim" },

    -- Syntax (main branch — master is archived, see treesitter.lua for why)
    { src = "https://github.com/nvim-treesitter/nvim-treesitter", version = "main" },
    { src = "https://github.com/nvim-treesitter/nvim-treesitter-textobjects", version = "main" },

    -- LSP + tooling
    { src = "https://github.com/neovim/nvim-lspconfig" },
    { src = "https://github.com/mason-org/mason.nvim" },
    { src = "https://github.com/mason-org/mason-lspconfig.nvim" },
    { src = "https://github.com/folke/lazydev.nvim" },
    -- JSON/YAML schema catalog (library only, consumed in lsp.lua by jsonls/yamlls)
    { src = "https://github.com/b0o/SchemaStore.nvim" },

    -- Debugger
    { src = "https://github.com/mfussenegger/nvim-dap" },
    { src = "https://github.com/rcarriga/nvim-dap-ui" },
    { src = "https://github.com/nvim-neotest/nvim-nio" },
    -- (dap-cs intentionally NOT installed — it overwrites dap.configurations.cs)
    { src = "https://github.com/theHamsta/nvim-dap-virtual-text" },
    { src = "https://github.com/WhoIsSethDaniel/mason-tool-installer.nvim" },

    -- Test runner (xUnit / nUnit / MSTest via VSTest; supports .sln + .slnx)
    { src = "https://github.com/nvim-neotest/neotest" },
    { src = "https://github.com/nsidorenco/neotest-vstest" },

    -- Completion (LSP-backed) + Supermaven AI ghost text
    { src = "https://github.com/saghen/blink.cmp" },
    { src = "https://github.com/saghen/blink.lib" },
    { src = "https://github.com/supermaven-inc/supermaven-nvim" },

    -- Snippets (LuaSnip engine + friendly-snippets library; blink uses them)
    { src = "https://github.com/L3MON4D3/LuaSnip" },
    { src = "https://github.com/rafamadriz/friendly-snippets" },

    -- Pickers — fff for files + grep; plenary kept as transitive dep of
    -- neo-tree / neotest / lazygit / nvim-notify
    { src = "https://github.com/nvim-lua/plenary.nvim" },
    { src = "https://github.com/dmtrKovalenko/fff.nvim" },

    -- Harpoon (v2) — BENCHED (unused). Uncomment here + "harpoon" in init.lua to restore.
    -- { src = "https://github.com/ThePrimeagen/harpoon", version = "harpoon2" },

    -- UI: tabs, status, icons, indent guides, hex-colour preview, markdown render
    { src = "https://github.com/akinsho/bufferline.nvim" },
    { src = "https://github.com/nvim-lualine/lualine.nvim" },
    { src = "https://github.com/nvim-tree/nvim-web-devicons" },
    { src = "https://github.com/lukas-reineke/indent-blankline.nvim" },
    -- catgoose fork, not norcalli/: upstream's last commit is 2021-04-28 and it
    -- calls vim.tbl_flatten, which is removed in nvim 0.13 (currently a startup
    -- deprecation warning, later a hard break). The fork is the maintained
    -- continuation and keeps the same option names.
    { src = "https://github.com/catgoose/nvim-colorizer.lua" },
    { src = "https://github.com/MeanderingProgrammer/render-markdown.nvim" },
    { src = "https://github.com/s1n7ax/nvim-window-picker" },
    -- Markdown: browser live-preview (pure Lua, no node/deno) + paste-image
    { src = "https://github.com/brianhuster/live-preview.nvim" },
    { src = "https://github.com/HakonHarnes/img-clip.nvim" },
    { src = "https://github.com/gaoDean/autolist.nvim" },
    { src = "https://github.com/mawkler/modicator.nvim" },

    -- Git
    { src = "https://github.com/kdheepak/lazygit.nvim" },
    { src = "https://github.com/lewis6991/gitsigns.nvim" },
    -- Branch/PR-scale diff review (gitsigns handles single files and hunks)
    { src = "https://github.com/sindrets/diffview.nvim" },
    -- Project-wide find &amp; replace
    { src = "https://github.com/MagicDuck/grug-far.nvim" },

    -- Diagnostics / quickfix browser + sessions
    { src = "https://github.com/folke/trouble.nvim" },
    { src = "https://github.com/folke/persistence.nvim" },

    -- Format
    { src = "https://github.com/stevearc/conform.nvim" },

    -- Motion / navigation
    { src = "https://github.com/folke/flash.nvim" },
    -- Search match count + current-index virtual text ("highlight lens")
    { src = "https://github.com/kevinhwang91/nvim-hlslens" },
    -- Treesitter-based editing: split/join blocks, tab out of brackets/quotes
    { src = "https://github.com/Wansmer/treesj" },
    { src = "https://github.com/abecodes/tabout.nvim" },
    -- smart-splits over vim-tmux-navigator: it also hands off to WezTerm (via
    -- `wezterm cli activate-pane-direction`), so the same C-h/j/k/l crosses the
    -- split edge on Windows/WezTerm as well as inside tmux on WSL.
    { src = "https://github.com/mrjones2014/smart-splits.nvim" },
    { src = "https://github.com/akinsho/toggleterm.nvim" },

    -- Detect indent width (2/4/tab) per file so <CR> matches the file's style
    { src = "https://github.com/NMAC427/guess-indent.nvim" },

    -- mini.* umbrella — single repo, multiple modules (ai, pairs, comment, surround)
    { src = "https://github.com/echasnovski/mini.nvim" },

    -- Inline diagnostics on cursor line + code-action picker with diff preview
    { src = "https://github.com/rachartier/tiny-inline-diagnostic.nvim" },
    { src = "https://github.com/rachartier/tiny-code-action.nvim" },

    -- Floating cmdline + prettier notifications
    { src = "https://github.com/folke/noice.nvim" },
    { src = "https://github.com/MunifTanjim/nui.nvim" },
    { src = "https://github.com/rcarriga/nvim-notify" },

    -- AI side panels
    { src = "https://github.com/coder/claudecode.nvim" },
    -- omp has no nvim plugin yet → driven via lua/plugins/omp.lua (terminal split)

    -- Typing practice (:Typr / :TyprStats); volt is its UI library
    { src = "https://github.com/nvzone/typr" },
    { src = "https://github.com/nvzone/volt" },
}
