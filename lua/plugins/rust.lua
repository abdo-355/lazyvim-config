return {
  {
    "mason-org/mason.nvim",
    opts = function(_, opts)
      opts.ensure_installed = opts.ensure_installed or {}
      vim.list_extend(opts.ensure_installed, { "rust-analyzer" })
    end,
  },
  {
    "mrcjkb/rustaceanvim",
    opts = function(_, opts)
      opts.server = opts.server or {}

      local prev_on_attach = opts.server.on_attach
      opts.server.on_attach = function(client, bufnr)
        if prev_on_attach then
          prev_on_attach(client, bufnr)
        end

        vim.lsp.inlay_hint.enable(true, { bufnr = bufnr })

        local map = function(lhs, action, desc)
          vim.keymap.set("n", lhs, function()
            vim.cmd.RustLsp(action)
          end, { desc = desc, buffer = bufnr })
        end
        map("<leader>rd", "renderDiagnostic", "Rust Render Diagnostic")
        map("<leader>re", "explainError", "Rust Explain Error")
        map("<leader>rm", "expandMacro", "Rust Expand Macro")
        map("<leader>ro", "openDocs", "Rust Open Docs")
        map("<leader>rr", "runnables", "Rust Runnables")
        map("<leader>rt", "testables", "Rust Testables")
      end

      opts.server.default_settings = vim.tbl_deep_extend("force", opts.server.default_settings or {}, {
        ["rust-analyzer"] = {
          cargo = {
            targetDir = true,
          },
          checkOnSave = true,
          check = {
            command = "clippy",
            extraArgs = { "--no-deps" },
          },
          diagnostics = {
            enable = true,
            experimental = {
              enable = false,
            },
            styleLints = {
              enable = true,
            },
          },
          imports = {
            granularity = {
              group = "module",
            },
            prefix = "self",
          },
        },
      })
    end,
  },
}
