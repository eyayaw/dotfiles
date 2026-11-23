-- Rex keys in the tmux style: a ctrl+space prefix and vim motions.
-- Apply with `rex config reload`; `rex keymap` lists what loaded.

local prefix = "ctrl+space>"
local dirs = { h = "left", j = "down", k = "up", l = "right" }

-- press the prefix twice to send it to the program
rex.bind(prefix .. "ctrl+space", "pane.send_key", { key = "ctrl+space" })

rex.bind(prefix .. "s", "session.switch")
rex.bind(prefix .. "shift+4", "session.rename")

rex.bind(prefix .. "c", "client.tab.new")
rex.bind(prefix .. "n", "client.tab.next")
rex.bind(prefix .. "p", "client.tab.previous")
rex.bind(prefix .. ",", "client.tab.rename")
for i = 1, 9 do
  rex.bind(prefix .. i, "client.tab.goto", { index = i })
end

rex.bind(prefix .. "shift+\\", "pane.split", { direction = "right" })
rex.bind(prefix .. "-", "pane.split", { direction = "down" })
rex.bind(prefix .. "x", "pane.close")
rex.bind(prefix .. "z", "pane.zoom")
rex.bind(prefix .. "o", "pane.focus_next")
rex.bind(prefix .. "shift+1", "pane.move_to_new_tab")
for key, dir in pairs(dirs) do
  rex.bind(prefix .. key, "pane.focus", { direction = dir })
  rex.bind(prefix .. "shift+" .. key, "pane.move", { direction = dir })
end

-- scrollback: jump between shell prompts, search
rex.bind(prefix .. "[", "client.prompt.previous")
rex.bind(prefix .. "]", "client.prompt.next")
rex.bind(prefix .. "/", "client.find.open")

-- resize mode: hjkl resizes, shift for bigger steps, = balances, esc leaves
rex.mode("resize", { exclusive = true })
rex.bind(prefix .. "r", "client.mode.enter", { name = "resize" })
for key, dir in pairs(dirs) do
  rex.bind("resize/" .. key, "pane.resize", { direction = dir })
  rex.bind("resize/shift+" .. key, "pane.resize", { direction = dir, amount = 15 })
end
rex.bind("resize/=", "pane.balance")

-- vim-tmux-navigator: ctrl+hjkl moves between panes, but goes to vim and fzf,
-- which use it themselves, and to the terminal when no pane lies that way.
local uses_ctrl_hjkl = { vim = true, nvim = true, fzf = true }
for key, dir in pairs(dirs) do
  rex.bind("ctrl+" .. key, function(ctx, ev)
    local proc = rex.block.call("com.superlogical.terminal", "process",
      { block_id = ctx.block_id })
    local fg = proc and proc.foreground
    if fg and uses_ctrl_hjkl[fg.name] then return false end
    local before = rex.session.view{}
    local after = rex.session.focus_direction{ direction = dir }
    -- revision is unchanged when focus did not move
    return before ~= nil and after ~= nil and after.revision ~= before.revision
  end)
end
