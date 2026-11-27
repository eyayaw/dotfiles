-- Rex keys and settings: ⌘ chords for the everyday moves, a ⌘J menu that groups the rest by what
-- they act on, and where Rex resumes Claude.
-- A key not bound here keeps Rex's default: https://www.superlogical.com/rex/docs/reference/mac-actions.
--
-- After an edit, run `rex config check && rex config reload`. Two scripts in the dotfiles repo
-- check more: scripts/rex-test.sh shows what an edit changed in what the actions do, and
-- scripts/rex-check.sh, for after a Rex update, lists bindings whose action Rex no longer has.

local workspace = require("workspace") -- the program and repo actions under ⌘J

-- Settings ------------------------------------------------------------------------------------

-- After a restart, Rex resumes Claude only in a folder under the project picker's roots. Rex
-- server 0.1.0-preview.23 has no rex.set, and there Claude resumes in any folder.
if rex.set then rex.set("resume.trust.claude.dir", workspace.repo_roots) end

-- Chords --------------------------------------------------------------------------------------

-- ⌃⌘ arrows resize the pane, repeating while held, and ⌃⌘= evens out the splits.
rex.bind("ctrl+cmd+left", "pane.resize", { direction = "left" })
rex.bind("ctrl+cmd+right", "pane.resize", { direction = "right" })
rex.bind("ctrl+cmd+up", "pane.resize", { direction = "up" })
rex.bind("ctrl+cmd+down", "pane.resize", { direction = "down" })
rex.bind("ctrl+cmd+=", "pane.balance")
rex.bind("alt+cmd+n", "pane.new_floating")

-- ⌥⌘[ and ⌥⌘] go back and forward through the panes you visited, in any tab or session, and
-- ⌥⇧⌘[ and ⌥⇧⌘] move the tab.
rex.bind("alt+cmd+[", "client.navigate.back")
rex.bind("alt+cmd+]", "client.navigate.forward")
rex.bind("alt+shift+cmd+[", "client.tab.move.backward")
rex.bind("alt+shift+cmd+]", "client.tab.move.forward")

rex.bind("shift+cmd+r", "client.tab.rename")
rex.bind("alt+shift+cmd+r", "session.rename")

-- ⌘B toggles the sidebar, as in Zed and VS Code, and ⌘/ opens the palette.
rex.bind("cmd+/", "client.palette.toggle")
rex.bind("cmd+b", "client.sidebar.toggle")

-- ⌘J tree -------------------------------------------------------------------------------------

-- ⌘J opens a menu of nouns, a noun opens its verbs, and a verb runs. A noun can hold nouns, as
-- ⌘J a holds one per agent, and a key can run at once, as ⌘J e opens the repo in Zed. Each list
-- is a key mode, which Rex shows at once under the mode's name and ends after one of its keys.
-- Backspace goes up one list, Escape leaves, and any other key does nothing.
--
-- A verb keeps its letter in every noun that has it: n new, x close, o the others, r rename,
-- [ ] previous and next, m move, and arrows a direction. The agents and consoles come from
-- workspace.lua with their keys and menus, so every program has the same n beside, t tab, and
-- f float.

-- Rex shows a binding's arguments after its title, so ⌘J v m runs this action for a plain one.
rex.action({
  name = "appearance_toggle",
  title = "Toggle Light/Dark",
  description = "Switches between the light and the dark appearance.",
  category = "View",
  keywords = "appearance theme mode",
  run = function()
    rex.client.queue("client.appearance.switch_mode", { mode = "toggle" })
  end,
})

-- A named list of { key, action } entries, where an entry's action can be another group.
local function group(name, verbs)
  return { name = name, verbs = verbs }
end

local menu = group("menu", {
  { "j", group("jump", {
    { "j", "pane.go_to" }, -- needs Rex's experimental New Quick Switcher setting
    { "d", "pane.go_to_directory" },
    { "a", "pane.view_activity" },
    { "[", "client.navigate.back" },
    { "]", "client.navigate.forward" },
  }) },
  { "p", group("pane", {
    { "n", "pane.split.auto" },
    { "left", "pane.split.left" },
    { "right", "pane.split.right" },
    { "up", "pane.split.up" },
    { "down", "pane.split.down" },
    { "x", "pane.close" },
    { "o", "pane.close_others" },
    { "r", "pane.rename" },
    { "z", "pane.zoom" },
    { "f", "pane.float" },
    { "[", "pane.focus_previous" },
    { "]", "pane.focus_next" },
    { "c", "pane.copy_id" },
    { "m", group("move", {
      { "left", "pane.move.left" },
      { "right", "pane.move.right" },
      { "up", "pane.move.up" },
      { "down", "pane.move.down" },
      { "t", "pane.move_to_tab" },
      { "n", "pane.move_to_new_tab" },
    }) },
    { "i", group("insert", {
      { "f", "pane.insert_file" },
      { "p", "pane.insert_photo" },
      { "d", "pane.insert_path" },
    }) },
  }) },
  { "t", group("tab", {
    { "n", "client.tab.new" },
    { "x", "client.tab.close" },
    { "o", "client.tab.close_others" },
    { "r", "client.tab.rename" },
    { "[", "client.tab.previous" },
    { "]", "client.tab.next" },
    { "m", "client.tab.move_to_new_window" },
    { ",", "client.tab.move_to_previous_session" }, -- the < and > keys
    { ".", "client.tab.move_to_next_session" },
    { "u", "client.tab.mute" },
  }) },
  { "s", group("session", {
    { "n", "session.new" },
    { "h", "session.new.on_host" },
    { "x", "session.close" },
    { "u", "session.undo_close" },
    { "r", "session.rename" },
    { "s", "session.switch" },
    { "[", "session.previous" },
    { "]", "session.next" },
    { "c", "session.collapse" },
    { "o", "session.collapse_others" },
    { "e", "session.expand" },
  }) },
  { "h", group("host", {
    { "s", "client.host.switch" },
    { "a", "client.host.add" },
    { "x", "client.host.remove" },
    { "c", "client.host.connect" },
    { "d", "client.host.disconnect" },
    { "p", "client.host.forward_port" },
  }) },
  { "v", group("view", {
    { "t", "client.theme.change" },
    { "m", "appearance_toggle" },
    { "r", "client.config.reload" },
    { "c", "client.config.copy_path" },
    { "f", "client.sidebar.filter.focus" },
  }) },
  { "a", group("agents", workspace.agents) },
  { "c", group("console", workspace.consoles) },
  { "g", group("git", {
    { "g", "repo_lazygit" },
    { "b", "repo_browser" },
    { "p", "repo_pull_request" },
    { "a", "repo_ci" },
    { "i", "repo_issues" },
  }) },
  { "e", "repo_editor" },
})

-- Binds a group's keys in its mode, the keys of each group inside it in theirs, and backspace
-- to the group above. Rex lists a mode's last binding first, so each list is bound from its end.
-- The mode is exclusive, so a key it doesn't bind never reaches the pane.
local function bind(list, above)
  rex.mode(list.name, { exclusive = true })
  if above ~= nil then
    rex.bind(list.name .. "/backspace", "client.mode.enter", { name = above, once = true })
  end
  for i = #list.verbs, 1, -1 do
    local key, action = list.verbs[i][1], list.verbs[i][2]
    if type(action) == "table" then
      rex.bind(list.name .. "/" .. key, "client.mode.enter", { name = action.name, once = true })
      bind(action, list.name)
    else
      rex.bind(list.name .. "/" .. key, action)
    end
  end
end

rex.bind("cmd+j", "client.mode.enter", { name = "menu", once = true })
bind(menu)
