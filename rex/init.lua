-- Apply changes with: rex config reload

-- Ask for the process and not the reported pwd, which is empty while a program like claude runs
local function pane_dir(block_id)
  local info, err = rex.block.call("com.superlogical.terminal", "process", { block_id = block_id })
  if not info then error(err, 0) end

  if info.foreground and info.foreground.cwd then return info.foreground.cwd end

  -- Rex can't read the folder of a root program like top or sudo, so use the shell that started it
  for _, process in ipairs(info.ancestors or {}) do
    if process.cwd then return process.cwd end
  end
end

local function float_centered(ctx, tab_fraction, command)
  local offset = (1 - tab_fraction) / 2
  local layer, err = rex.session.new_layer{
    bounds = { offset, offset, tab_fraction, tab_fraction },
    focus = true,
    layout = rex.layout.block{
      flavor = "com.superlogical.terminal.shell",
      -- interactive reads .zshrc, which puts claude and node on PATH for nvim opened from lazygit
      options = { command = command, interactive = command ~= nil, cwd = pane_dir(ctx.block_id) },
    },
  }
  if not layer then error(err, 0) end
end

rex.action{
  name = "float_lazygit",
  title = "Float Lazygit",
  run = function(ctx) float_centered(ctx, 0.9, { "lazygit" }) end,
}

rex.action{
  name = "float_shell",
  title = "Float Shell",
  run = function(ctx) float_centered(ctx, 0.6) end,
}

rex.action{
  name = "float_btop",
  title = "Float Btop",
  run = function(ctx) float_centered(ctx, 0.9, { "btop" }) end,
}

rex.bind("ctrl+b>g", "float_lazygit")
rex.bind("ctrl+b>t", "float_shell")
rex.bind("ctrl+b>b", "float_btop")
-- ctrl+b now starts a sequence, so pressing it twice sends one to the terminal
rex.bind("ctrl+b>ctrl+b", "pane.send_key", { key = "ctrl+b" })
