return {
  {
    "folke/snacks.nvim",
    opts = {
      picker = {
        sources = {
          explorer = { hidden = true },
        },
      },
    },
  },
  {
    "folke/snacks.nvim",
    opts = function()
      -- The explorer re-reads git status only when .git/index changes. git commit writes the index
      -- before it moves the branch, so the explorer keeps showing committed files as staged.
      -- HEAD.lock goes away once the branch has moved, so treat it as an index change too.
      local Watch = require("snacks.explorer.watch")
      local start = Watch.start
      Watch.start = function(path, cb)
        if cb and vim.fs.basename(path) == ".git" then
          local on_change = cb
          cb = function(file, events)
            local name = vim.fs.basename(file)
            if name == "HEAD" or name == "HEAD.lock" then
              file = path .. "/index"
            end
            on_change(file, events)
          end
        end

        return start(path, cb)
      end
    end,
  },
}
