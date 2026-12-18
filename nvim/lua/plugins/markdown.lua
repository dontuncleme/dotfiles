return {
  {
    "mfussenegger/nvim-lint",
    opts = {
      linters = {
        -- base config for every buffer, a project's own config still overrides it
        ["markdownlint-cli2"] = {
          args = { "--config", vim.fn.stdpath("config") .. "/.markdownlint.yaml", "-" },
        },
      },
    },
  },
}
