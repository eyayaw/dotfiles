-- Runs the actions of workspace.lua on the throwaway repos rex-test.sh builds, and writes how
-- each is listed and what it did to $REX_TEST_ROOT/record. git, find, stat, and test really run.
-- Everything else an action reaches is answered from the scene it runs in and recorded: Rex's
-- panes and pickers, and the programs open, gh, and mktemp.

local ROOT, CONFIG = os.getenv("REX_TEST_ROOT"), os.getenv("REX_TEST_CONFIG")
local APP = ROOT .. "/roots/app"

-- Panes too long for one reply: 1.3 MB of text, and 0.9 MB, which fits in bytes but not once
-- Rex has written its line ends as two characters each.
local LONG_PANE = ("0123456789 a line of the pane\n"):rep(42000) .. "the last line\n"
local FULL_PANE = "the first line\n" .. ("0123456789 a line of the pane\n"):rep(30000)
local run_program = rex.exec

-- The record ----------------------------------------------------------------------------------

local log = {}

-- value as text, a table's keys in order.
local function show(value)
  if type(value) ~= "table" then return tostring(value) end
  local keys = {}
  for key in pairs(value) do table.insert(keys, key) end
  table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
  local parts = {}
  for _, key in ipairs(keys) do table.insert(parts, tostring(key) .. "=" .. show(value[key])) end
  return "{" .. table.concat(parts, ", ") .. "}"
end

local root_pattern = ROOT:gsub("%p", "%%%0")

local function note(what, value)
  table.insert(log, ((what .. " " .. show(value)):gsub(root_pattern, "<root>")))
end

-- What the running action finds: cwd, reply, gh, rex_down, no_program, long_pane.
local scene = {}

-- A Rex call that makes a pane: recorded, and refused in a scene where Rex is down.
local function record(what)
  return function(args)
    note(what, args)
    if scene.rex_down then return nil, "connection lost" end
    return {}
  end
end

-- Rex, as the actions see it ------------------------------------------------------------------

local actions, names = {}, {}
local pane_files = 0 -- the files mktemp has named

local function result(ok, stdout, stderr)
  return { ok = ok, code = ok and 0 or 1, stdout = stdout or "", stderr = stderr or "" }
end

local fake_rex = {
  action = function(spec)
    actions[spec.name] = spec
    table.insert(names, spec.name)
    note("action " .. spec.name, {
      title = spec.title, description = spec.description, category = spec.category,
      keywords = spec.keywords,
    })
  end,
  exec = function(argv, options)
    local program = argv[1]:match("[^/]+$")
    if program == "open" then
      note("open", { unpack(argv, 2) })
      return result(true)
    elseif program == "gh" then
      note("gh", { args = table.concat(argv, " ", 2), cwd = options.cwd })
      -- `gh repo view --json FIELD` is answered by its field, and any other call by its command.
      local call = argv[2] == "repo" and argv[5] or argv[2]
      return (scene.gh or {})[call] or error("the scene has no gh " .. call .. " result", 0)
    elseif program == "mktemp" then
      pane_files = pane_files + 1
      scene.pane_file = ROOT .. "/rex-pane." .. pane_files
      return result(true, scene.pane_file .. "\n")
    end
    return run_program(argv, options)
  end,
  block = {
    call = function(_, method, args)
      note("block " .. method, args)
      if method == "process" then
        return scene.no_program and {} or { foreground = { cwd = scene.cwd } }
      elseif method == "format" and not scene.long_pane then
        return { content = "text of the pane\n" }
      elseif method == "format" then
        return { content = scene.long_pane:sub(1, 1000), id = 7, total = #scene.long_pane }
      elseif method == "blob_read" then
        -- Rex may send less than was asked for; here it is never more than 600,000 bytes.
        local data = scene.long_pane:sub(args.offset + 1, args.offset + 600000)
        return { data = data, eof = args.offset + #data == #scene.long_pane }
      end
      error("no answer for the block method " .. method, 0)
    end,
  },
  ui = {
    pick = function(spec)
      local items = spec.items
      spec.items = nil
      note("pick", spec)
      for _, item in ipairs(items) do note("  item", item) end
      local reply = scene.reply
      return reply.first and items[1].id or reply.value, reply.reason, reply.detail
    end,
  },
  session = {
    new_split = record("new_split"),
    new_window = record("new_window"),
    new_layer = record("new_layer"),
  },
  client = { queue = function(name, args) note("queue " .. name, args) end },
  layout = {
    block = function(spec) return { block = spec } end,
    horizontal = function(share, a, b) return { horizontal = { share, a, b } } end,
    vertical = function(share, a, b) return { vertical = { share, a, b } } end,
  },
}

-- Loads workspace.lua with fake_rex for rex.
local function load_workspace()
  local config = assert(io.open(CONFIG .. "/workspace.lua"))
  local source = config:read("*a")
  config:close()
  local chunk, err = loadstring(source, "workspace.lua")
  if not chunk then error(err, 0) end
  return setfenv(chunk, setmetatable({ rex = fake_rex }, { __index = _G }))()
end

local workspace = load_workspace()

-- The project picker searches the test's repos, not yours.
while #workspace.repo_roots > 0 do table.remove(workspace.repo_roots) end
table.insert(workspace.repo_roots, ROOT .. "/roots")

-- Scenes --------------------------------------------------------------------------------------

-- Runs action as title, in a scene: the focused pane's cwd (false for no pane), how the action
-- was run, the reply to its picker, gh's results, and whether Rex is down.
-- git's own messages change with its version, so the record keeps only that git gave one.
local function run(title, action, new_scene)
  scene = new_scene
  table.insert(log, "")
  table.insert(log, "== " .. title .. ": " .. action)
  local ctx = { session_id = "SESSION", origin = scene.origin }
  if scene.cwd ~= false then ctx.block_id = "PANE" end
  local ok, failure = pcall(actions[action].run, ctx, {})
  if not ok then note("error", (tostring(failure):gsub("^git: .*", "git: (git's message)"))) end
  if scene.pane_file then
    local file = io.open(scene.pane_file)
    local text = file and file:read("*a") or "nothing: it was never written"
    if file then file:close() end
    if #text > 100 then
      text = #text .. " bytes, from [" .. text:match("^[^\n]*") .. "] to ["
        .. text:match("([^\n]*)\n$") .. "]"
    end
    note("  the file holds", text)
  end
end

-- The folder, branch, and last commit of each worktree of the app repo, and what remote-only
-- tracks.
local function note_worktrees()
  local list = run_program({ "/usr/bin/git", "worktree", "list", "--porcelain" }, { cwd = APP })
  local tree
  for line in list.stdout:gmatch("[^\n]+") do
    tree = line:match("^worktree (.+)") or tree
    local branch = line:match("^branch refs/heads/(.+)") or line:match("^detached$")
    if branch then
      local last = run_program({ "/usr/bin/git", "log", "-1", "--format=%s" }, { cwd = tree })
      note("  worktree", tree .. " on " .. branch .. " at " .. last.stdout:gsub("%s+$", ""))
    end
  end
  local upstream = run_program({
    "/usr/bin/git", "rev-parse", "--abbrev-ref", "remote-only@{upstream}",
  }, { cwd = APP })
  note("  remote-only tracks", upstream.ok and upstream.stdout:gsub("%s+$", "") or "nothing")
end

note("agents", workspace.agents)
note("consoles", workspace.consoles)

-- Every action once, from the CLI, in the app repo on its default branch.
for _, name in ipairs(names) do
  run("in the repo", name, { cwd = APP, reply = { reason = "cancelled" } })
end

-- Where a pane is.
run("in a folder of the repo", "python_beside", { cwd = APP .. "/sub" })
run("outside a repo", "python_beside", { cwd = ROOT .. "/elsewhere" })
run("outside a repo", "repo_lazygit", { cwd = ROOT .. "/elsewhere" })
run("no pane", "claude_beside", { cwd = false })
run("no pane", "repo_issues", { cwd = false })
run("no pane", "claude_ask", { cwd = false })
run("a pane without a folder", "claude_tab", { cwd = "" })
run("a pane without a program", "claude_tab", { cwd = APP, no_program = true })
run("a pane too long for one reply", "claude_ask", { cwd = APP, long_pane = LONG_PANE })
run("a pane that only just doesn't fit", "claude_ask", { cwd = APP, long_pane = FULL_PANE })
run("Rex is down", "claude_beside", { cwd = APP, rex_down = true })

-- The project picker.
run("pick the first repo", "claude_project", { cwd = APP, reply = { first = true } })
run("pick a repo without a data folder", "claude_project", {
  cwd = APP, reply = { value = ROOT .. "/roots/lib" },
})
run("the picker fails", "claude_project", {
  cwd = APP, reply = { reason = "failed", detail = "the app went away" },
})

-- Worktrees, asked for from a linked worktree so the main repo has to be found.
local LINKED = APP .. "/.worktrees/feature-x"
run("a branch with a worktree", "claude_worktree", {
  cwd = LINKED, reply = { value = "feature/x" },
})
run("the main repo's branch", "claude_worktree", { cwd = LINKED, reply = { value = "main" } })
run("a new branch, typed", "claude_worktree", {
  cwd = LINKED, reply = { value = { text = "  topic/new  " } },
})
run("a branch only on the remote", "claude_worktree", {
  cwd = LINKED, reply = { value = "remote-only" },
})
run("a local branch", "claude_worktree", { cwd = LINKED, reply = { value = "local-only" } })
run("nothing typed", "claude_worktree", { cwd = LINKED, reply = { value = { text = "  " } } })
note_worktrees()
run_program({ "/bin/rm", "-rf", APP .. "/.worktrees/local-only" }, {})
run("a worktree whose folder is gone", "claude_worktree", {
  cwd = LINKED, reply = { value = "local-only" },
})

-- GitHub pages. The app repo's origin is an HTTPS URL on github.com, so only the pull request of
-- a branch takes a call to gh.
run("from a key", "repo_issues", { cwd = APP, origin = "key" })
run("from the palette", "repo_pull_request", { cwd = APP, origin = "palette" })
run("a branch with a pull request", "repo_pull_request", {
  cwd = LINKED, gh = { pr = result(true, "https://github.com/someone/app/pull/7\n") },
})
run("a branch without a pull request", "repo_pull_request", {
  cwd = LINKED, gh = { pr = result(true, "\n") },
})
run("gh fails", "repo_pull_request", {
  cwd = LINKED, gh = { pr = result(false, "", "HTTP 502\n") },
})
run("gh fails without a message", "repo_pull_request", {
  cwd = LINKED, gh = { pr = result(false) },
})
run("a branch", "repo_ci", { cwd = LINKED })
run("a detached HEAD", "repo_ci", { cwd = APP .. "/.worktrees/detached" })
run("a detached HEAD", "repo_pull_request", { cwd = APP .. "/.worktrees/detached" })

-- The other forms an origin on github.com takes, and origins that leave the page to gh.
local function set_origin(url)
  run_program({ "/usr/bin/git", "remote", "set-url", "origin", url }, { cwd = APP })
end
for _, url in ipairs({
  "git@github.com:someone/app.git",
  "ssh://git@github.com/someone/app.git",
  "https://github.com/someone/app",
}) do
  set_origin(url)
  run("the origin " .. url, "repo_browser", { cwd = APP })
end
set_origin("git@github-work:someone/app.git")
run("an origin under an SSH host alias", "repo_issues", {
  cwd = APP, gh = { url = result(true, "https://github.com/someone/app\n") },
})
set_origin("https://gitlab.com/someone/app.git")
run("an origin on another host", "repo_browser", {
  cwd = APP, gh = { url = result(false, "", "no git remote points to a known GitHub host\n") },
})
set_origin("https://github.com/someone/app.git")
run_program({ "/usr/bin/git", "remote", "set-head", "origin", "--delete" }, { cwd = APP })
run("no origin/HEAD, on the default branch", "repo_pull_request", {
  cwd = APP, gh = { defaultBranchRef = result(true, "main\n") },
})

local file = assert(io.open(ROOT .. "/record", "w"))
file:write(table.concat(log, "\n"), "\n")
file:close()
