return {
  "neovim/nvim-lspconfig",
  opts = {
    diagnostics = {
      -- Show full, non-truncated diagnostics only for the cursor line instead of
      -- cluttering/truncating end-of-line virtual text across the buffer.
      virtual_text = false,
      virtual_lines = {
        current_line = true,
      },
    },
  },
}
