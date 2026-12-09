return {
  "nvim-neo-tree/neo-tree.nvim",
  opts = {
    -- Suppress INFO notifications such as "(fs) Skipping wait for gitignored items..."
    log_level = vim.log.levels.WARN,
    filesystem = {
      -- Avoid OS file-watcher churn from Cargo writing to target/ and the 200ms gitignore wait
      use_libuv_file_watcher = false,
    },
  },
}
