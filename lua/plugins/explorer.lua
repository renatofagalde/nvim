-- Put the file explorer (Snacks picker explorer) on the RIGHT side.
-- LazyVim uses the Snacks explorer by default (<leader>e / <leader>E),
-- so the right-side position is set on the Snacks picker source, not neo-tree.
return {
  "folke/snacks.nvim",
  opts = {
    picker = {
      sources = {
        explorer = {
          layout = { layout = { position = "right" } },
        },
      },
    },
  },
}
