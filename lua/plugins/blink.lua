-- Make <Tab> accept/confirm completion (VSCode-like "super-tab").
-- Tab: accept the selected item (or jump snippet placeholders); Shift-Tab: back.
return {
  "saghen/blink.cmp",
  opts = {
    keymap = {
      preset = "super-tab",
    },
    completion = {
      -- show the completion menu automatically while typing
      menu = { auto_show = true },
      -- preview the selected item inline as you navigate
      ghost_text = { enabled = true },
    },
  },
}
