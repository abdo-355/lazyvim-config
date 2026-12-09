return {
  "neovim/nvim-lspconfig",
  init = function()
    if vim.g._diagnostic_clamp_end_lnum then
      return
    end
    vim.g._diagnostic_clamp_end_lnum = true

    local orig_set = vim.diagnostic.set
    vim.diagnostic.set = function(namespace, bufnr, diagnostics, opts)
      if type(diagnostics) == "table" and (bufnr == nil or type(bufnr) == "number") then
        local resolved_buf = vim._resolve_bufnr(bufnr)
        if vim.api.nvim_buf_is_valid(resolved_buf) and vim.api.nvim_buf_is_loaded(resolved_buf) then
          local line_count = vim.api.nvim_buf_line_count(resolved_buf)
          for _, d in ipairs(diagnostics) do
            if type(d) == "table" and d.end_lnum and d.lnum and d.end_lnum > d.lnum and (d.end_col or 0) == 0 then
              local new_end_lnum = d.end_lnum - 1
              if new_end_lnum >= 0 and new_end_lnum < line_count then
                local line = vim.api.nvim_buf_get_lines(resolved_buf, new_end_lnum, new_end_lnum + 1, false)[1] or ""
                d.end_lnum = new_end_lnum
                d.end_col = #line
              end
            end
          end
        end
      end
      return orig_set(namespace, bufnr, diagnostics, opts)
    end
  end,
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
