-- Same rules as the Git conventions in claude/CLAUDE.md and the commit-msg hook.
local commit_prompt = table.concat({
  "Write 5 alternative commit subject lines for the staged diff on stdin.",
  "Format: <type>[optional scope]: <description>, Conventional Commits 1.0.0.",
  "Type is one of feat, fix, refactor, chore, docs, test, perf.",
  "Use feat only for user-facing features, docs or config or tooling changes are docs or chore.",
  "Scope is lowercase. Mark breaking changes with ! before the colon.",
  "Imperative mood, at most 72 characters, plain words, no em-dash, no emoji.",
  "One per line, no numbering, no code fences, nothing else.",
}, " ")

local function generate_commit_message()
  local diff = vim.system({ "git", "diff", "--cached" }, { text = true }):wait()
  if diff.code ~= 0 or diff.stdout == "" then
    vim.notify("Nothing staged", vim.log.levels.WARN)
    return
  end

  -- Claude takes longer than the default notification timeout, so keep it until the reply comes.
  local notification_id = "generate-commit-message"
  Snacks.notifier.notify("Generating commit message...", "info", { id = notification_id, timeout = false })
  vim.system(
    { "claude", "-p", "--model", "haiku", commit_prompt },
    { stdin = diff.stdout, text = true },
    function(result)
      vim.schedule(function()
        Snacks.notifier.hide(notification_id)
        if result.code ~= 0 then
          vim.notify("claude failed: " .. result.stderr, vim.log.levels.ERROR)
          return
        end

        local messages = vim.tbl_filter(function(line)
          return line ~= ""
        end, vim.split(result.stdout, "\n"))
        vim.ui.select(messages, { prompt = "Commit message" }, function(choice)
          if choice then
            vim.api.nvim_set_current_line(choice)
          end
        end)
      end)
    end
  )
end

vim.api.nvim_create_autocmd("FileType", {
  pattern = "gitcommit",
  callback = function(event)
    vim.keymap.set("n", "<leader>ag", generate_commit_message, { buffer = event.buf, desc = "Generate commit message" })
  end,
})
