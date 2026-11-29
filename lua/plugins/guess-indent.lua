-- guess-indent.nvim: read each file's indent width (2/4 spaces or tabs) when it
-- opens and set shiftwidth/tabstop/expandtab buffer-locally. Without it the
-- global shiftwidth=4 makes <CR> over-indent in 2-space files (JSON, YAML …),
-- since treesitter/cindent indent by shiftwidth. New/empty files keep the
-- options.lua defaults.
require("guess-indent").setup({
    auto_cmd = true,
    override_editorconfig = false, -- .editorconfig wins when present
    filetype_exclude = { "netrw", "tutor", "neo-tree", "oil", "toggleterm" },
    buftype_exclude = { "help", "nofile", "terminal", "prompt" },
})
