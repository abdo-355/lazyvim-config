local sqlfluff_config = vim.fn.stdpath("config") .. "/.sqlfluff"
local formatter_script = vim.fn.stdpath("config") .. "/sql-format.py"
local uvx = vim.fn.expand("~/.local/bin/uvx")
local dialects = { sql = "postgres", pgsql = "postgres", mysql = "mysql", plsql = "oracle" }

local function baseline_for(filename)
  local directory = vim.fs.dirname(filename)
  local flan_root
  while directory do
    local path = directory .. "/scripts/ci/sql-lint-baseline.json"
    if vim.uv.fs_stat(path) then
      local file = io.open(path, "r")
      if not file then
        return nil, nil
      end
      local ok, decoded = pcall(vim.json.decode, file:read("*a"))
      file:close()
      if ok and type(decoded) == "table" then
        return decoded.findings and decoded.findings[filename:sub(#directory + 2)] or nil, directory
      end
      return nil, nil
    end
    if vim.uv.fs_stat(directory .. "/scripts/ci/sqlfluff.sh") then
      flan_root = directory
    end
    local parent = vim.fs.dirname(directory)
    if parent == directory then
      break
    end
    directory = parent
  end
  if flan_root then
    local file = io.open(vim.fn.stdpath("config") .. "/sql-lint-baseline.json", "r")
    if file then
      local ok, decoded = pcall(vim.json.decode, file:read("*a"))
      file:close()
      if ok and type(decoded) == "table" then
        return decoded.findings and decoded.findings[filename:sub(#flan_root + 2)] or nil, flan_root
      end
    end
  end
  return nil, nil
end

local function parse_sqlfluff(output, bufnr)
  local ok, decoded = pcall(vim.json.decode, output)
  if not ok or type(decoded) ~= "table" then
    return {}
  end
  local baseline = baseline_for(vim.api.nvim_buf_get_name(bufnr)) or {}
  local lines = vim.api.nvim_buf_get_lines(bufnr, 0, -1, false)
  local seen = {}
  local diagnostics = {}
  for _, item in ipairs(decoded) do
    for _, violation in ipairs(item.violations or {}) do
      local code = violation.code or ""
      local description = violation.description or "SQL issue"
      local normalized = description:gsub("^Line %d+, Position %d+: ", "")
      local line = vim.trim(lines[violation.start_line_no or 1] or "")
      local key = table.concat({ code, normalized, line }, "\31")
      seen[key] = (seen[key] or 0) + 1
      if seen[key] > (baseline[key] or 0) then
        table.insert(diagnostics, {
          lnum = math.max(0, (violation.start_line_no or 1) - 1),
          col = math.max(0, (violation.start_line_pos or 1) - 1),
          end_lnum = math.max(0, (violation.end_line_no or violation.start_line_no or 1) - 1),
          end_col = math.max(0, (violation.end_line_pos or violation.start_line_pos or 1) - 1),
          severity = code == "PRS" and vim.diagnostic.severity.ERROR or vim.diagnostic.severity.WARN,
          message = description,
          code = code,
          source = "sqlfluff",
        })
      end
    end
  end
  return diagnostics
end

return {
  {
    "nvim-treesitter/nvim-treesitter",
    optional = true,
    opts = function(_, opts)
      opts.ensure_installed = opts.ensure_installed or {}
      if not vim.tbl_contains(opts.ensure_installed, "sql") then
        table.insert(opts.ensure_installed, "sql")
      end
    end,
    init = function()
      vim.filetype.add({ extension = { pgsql = "pgsql", sqlc = "sql" } })
    end,
  },
  {
    "mason-org/mason.nvim",
    optional = true,
    opts = function(_, opts)
      opts.ensure_installed = vim.tbl_filter(function(name)
        return name ~= "sqlfluff"
      end, opts.ensure_installed or {})
    end,
  },
  {
    "mfussenegger/nvim-lint",
    optional = true,
    opts = function(_, opts)
      opts.linters = opts.linters or {}
      opts.linters_by_ft = opts.linters_by_ft or {}
      for filetype, dialect in pairs(dialects) do
        local name = "sqlfluff_" .. dialect
        opts.linters[name] = {
          cmd = uvx,
          args = {
            "--from", "sqlfluff==4.2.2", "sqlfluff", "lint", "--format=json",
            "--dialect=" .. dialect, "--config", sqlfluff_config, "-",
          },
          stdin = true,
          stream = "stdout",
          ignore_exitcode = true,
          parser = parse_sqlfluff,
        }
        opts.linters_by_ft[filetype] = { name }
      end
    end,
  },
  {
    "stevearc/conform.nvim",
    optional = true,
    opts = function(_, opts)
      opts.formatters = opts.formatters or {}
      opts.formatters_by_ft = opts.formatters_by_ft or {}
      for filetype, dialect in pairs(dialects) do
        local name = "sqlfluff_" .. dialect
        opts.formatters[name] = {
          command = "/usr/bin/python3",
          args = { formatter_script, dialect },
          stdin = true,
        }
        opts.formatters_by_ft[filetype] = { name }
      end
    end,
  },
}
