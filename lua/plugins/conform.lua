return {
  "stevearc/conform.nvim",
  opts = {
    formatters_by_ft = {
      rust = { "rustfmt", lsp_format = "fallback" },
      toml = { "taplo" },
    },
    formatters = {
      prettier = {
        prepend_args = { "--single-quote", "false" },
      },
    },
  },
}