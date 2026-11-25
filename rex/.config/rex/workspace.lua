-- Actions that start agents and consoles, and open tools on the focused pane's repo. Each
-- program gets a menu of these actions, which init.lua binds under ⌘J. What is particular to
-- this Mac lives in SETTINGS.

local SETTINGS = {
  -- Programs whose actions run command in a shell, named after name and titled by title. key
  -- opens the program's menu under ⌘J a for an agent and ⌘J c for a console. An agent's ask
  -- starts it with a first prompt, and its resume opens its picker of past conversations.
  agents = {
    { key = "c", name = "claude", title = "Claude",
      command = "claude", ask = "claude", resume = "claude --resume" },
    { key = "x", name = "codex", title = "Codex",
      command = "codex", ask = "codex", resume = "codex resume" },
    -- agy resumes a conversation only by its ID, so it has no picker to open.
    { key = "a", name = "agy", title = "Antigravity",
      command = "agy", ask = "agy -i" },
  },
  consoles = {
    { key = "r", name = "r", title = "R", command = "arf" },
    -- uv run uses the project's environment inside a uv project.
    { key = "p", name = "python", title = "Python", command = "uv run python" },
  },
  agent_share = 0.55, -- of a project or worktree tab's width

  -- Where the project picker looks for repos, how many folders below a root a repo can sit,
  -- and which folders it never enters.
  repo_roots = { "~/Developer", "~/Documents/Projects" },
  repo_depth = 3,
  skip = { "archived", "node_modules", ".venv", ".worktrees" },
  -- A folder beside each repo, %s standing for the repo's name.
  -- When it exists, the repo's project tab gets a second shell there.
  data_sibling = "data-siblings/%s-data",

  editor = "Zed",
}

local HOME = os.getenv("HOME") or error("HOME is not set in Rex's environment", 0)
local TIMEOUT = 10 -- seconds an outside program may take
local REPLY_BYTES = 983040 -- the most text Rex sends in one reply
local TERMINAL = "com.superlogical.terminal"
local SHELL = TERMINAL .. ".shell"
local GIT = "/usr/bin/git"
local GH = "/opt/homebrew/bin/gh"

-- Strings and lists ---------------------------------------------------------------------------

local function trim(text)
  return (text:gsub("%s+$", ""))
end

local function basename(path)
  return path:match("[^/]+$")
end

local function dirname(path)
  return path:match("^(.*)/[^/]+$")
end

-- $HOME/x as ~/x, for display.
local function tilde(path)
  if path == HOME then return "~" end
  if path:sub(1, #HOME + 1) == HOME .. "/" then return "~" .. path:sub(#HOME + 1) end
  return path
end

-- text for a URL, with every byte but letters, digits, and -._~/ written as %XX.
local function percent_encode(text)
  return (text:gsub("[^%w%-._~/]", function(c) return ("%%%02X"):format(c:byte()) end))
end

-- How long ago time was, in the largest unit that fits, such as "5m ago", "3h ago", or "7mo ago".
local function ago(time)
  local count = math.floor(math.max(0, os.time() - time) / 60)
  for _, unit in ipairs({ { 60, "m" }, { 24, "h" }, { 30, "d" }, { 12, "mo" } }) do
    if count < unit[1] then return count .. unit[2] .. " ago" end
    count = math.floor(count / unit[1])
  end
  return count .. "y ago"
end

local function append(list, ...)
  for _, value in ipairs({ ... }) do table.insert(list, value) end
end

-- Rex calls -----------------------------------------------------------------------------------

-- Stops the action with Rex's message when the call before it failed.
local function check(result, err)
  if err ~= nil then error(err, 0) end
  return result
end

-- Runs a program and returns the result (ok, code, stdout, stderr) even when it failed. Give
-- the program's absolute path: Rex runs it without your shell's PATH.
local function exec(argv, cwd)
  local result, err = rex.exec(argv, { cwd = cwd, timeout = TIMEOUT })
  if result == nil then
    -- A missing cwd also reports "no such file", so only a failed posix_spawn means no program.
    if err:find("posix_spawn", 1, true) and err:find("no such file", 1, true) then
      err = basename(argv[1]) .. " is not installed at " .. argv[1]
        .. "; install it, or fix its path in workspace.lua"
    end
    error(err, 0)
  end
  if result.timed_out then error(basename(argv[1]) .. " took over " .. TIMEOUT .. " seconds", 0) end
  return result
end

-- exec for a program whose failure should stop the action, with what the program wrote to
-- stderr or its exit status.
local function must_exec(argv, cwd)
  local result = exec(argv, cwd)
  if not result.ok then
    local reason = trim(result.stderr)
    if reason == "" then reason = "exited with status " .. result.code end
    error(basename(argv[1]) .. ": " .. reason, 0)
  end
  return result
end

-- Runs macOS's open with args, such as a URL for the default browser, or "-a", app, path.
local function open(...)
  must_exec({ "/usr/bin/open", ... })
end

-- Opens url in the browser of the computer the action was run on. A key or the palette runs it in
-- an app, which can be on another computer than the server; the CLI runs it on the server's.
local function browse(ctx, url)
  if ctx.origin == "key" or ctx.origin == "palette" then
    rex.client.queue("client.url.open", { url = url })
  else
    open(url)
  end
end

-- What the person picked, or nil when they closed the picker or let it time out.
local function pick(spec)
  local value, reason, detail = rex.ui.pick(spec)
  if value == nil and reason ~= "cancelled" and reason ~= "timeout" then
    error("Rex could not show the picker (" .. (detail or reason) .. "); try again", 0)
  end
  return value
end

-- Panes and repos -----------------------------------------------------------------------------

-- The directory of the focused pane's foreground program, so a pane running an agent counts.
local function focused_dir(ctx)
  if ctx.block_id == nil then error("no pane has focus", 0) end
  local process = check(rex.block.call(TERMINAL, "process", { block_id = ctx.block_id }))
  local foreground = process.foreground or {}
  if foreground.cwd == nil or foreground.cwd == "" then
    error("the focused pane reports no directory; focus a terminal and try again", 0)
  end
  return foreground.cwd
end

-- The root of the git work tree holding dir, or nil when there is none, as inside .git.
local function repo_root(dir)
  local result = exec({ GIT, "rev-parse", "--show-toplevel" }, dir)
  if result.ok then return trim(result.stdout) end
  return nil
end

local function focused_repo(ctx)
  local dir = focused_dir(ctx)
  local root = repo_root(dir)
  if root == nil then error(tilde(dir) .. " is not in a git repo; cd into one and try again", 0) end
  return root
end

-- repo's checked-out branch, or "" when HEAD is detached.
local function current_branch(repo)
  return trim(must_exec({ GIT, "branch", "--show-current" }, repo).stdout)
end

-- The focused pane's screen and scrollback as text. Past what one reply holds, 960 KiB, it is
-- the last 960 KiB from the first whole line: Rex keeps the text and sends it in parts.
local function pane_text(ctx)
  local screen = check(rex.block.call(TERMINAL, "format", {
    block_id = ctx.block_id, format = "text", trim = true, unwrap = true, max_bytes = REPLY_BYTES,
  }))
  if screen.id == nil then return screen.content end
  local start = math.max(0, screen.total - REPLY_BYTES)
  local parts, offset = {}, start
  repeat
    local part = check(rex.block.call(TERMINAL, "blob_read", {
      block_id = ctx.block_id, id = screen.id, offset = offset, max_bytes = REPLY_BYTES,
    }))
    table.insert(parts, part.data)
    offset = offset + #part.data
  until part.eof or part.data == ""
  local text = table.concat(parts)
  -- A start inside the text falls inside a line, which goes.
  if start > 0 then text = text:gsub("^[^\n]*\n", "", 1) end
  return text
end

-- The repo root of the focused pane, or its directory outside a repo.
local function work_dir(ctx)
  local dir = focused_dir(ctx)
  return repo_root(dir) or dir
end

-- A shell in dir. Rex types program into it, so quitting the program leaves the shell open. The
-- space before it keeps the line out of the history of a zsh with hist_ignore_space set.
local function shell(dir, program)
  local options = { cwd = dir }
  if program ~= nil then options.initial_input = " " .. program .. "\n" end
  return rex.layout.block({ flavor = SHELL, options = options })
end

local function open_beside(ctx, layout)
  check(rex.session.new_split({
    session_id = ctx.session_id,
    anchor_id = ctx.block_id,
    direction = "horizontal",
    side = "after",
    focus = true,
    layout = layout,
  }))
end

-- A tab without a label takes its title from the program running in it.
local function open_tab(ctx, layout, label)
  check(rex.session.new_window({
    session_id = ctx.session_id, window_label = label, layout = layout,
  }))
end

-- A floating pane over the tab, margin of the tab's width and height clear on each side.
local function open_float(ctx, layout, margin)
  check(rex.session.new_layer({
    session_id = ctx.session_id,
    bounds = { margin, margin, 1 - 2 * margin, 1 - 2 * margin },
    focus = true,
    layout = layout,
  }))
end

-- A tab's layout: agent in dir on the left, and right, or a shell in dir, on the right.
local function agent_and_shell(dir, agent, right)
  return rex.layout.horizontal(SETTINGS.agent_share, shell(dir, agent.command), right or shell(dir))
end

-- Picker items for the repos under SETTINGS.repo_roots, the one whose index git wrote last first,
-- each saying how long ago that was.
local function find_repos()
  -- -H follows a root that is a symlink; .git sits one level below its repo, hence the + 1.
  local find = { "/usr/bin/find", "-H" }
  for _, root in ipairs(SETTINGS.repo_roots) do
    local in_home = root == "~" or root:sub(1, 2) == "~/"
    table.insert(find, in_home and HOME .. root:sub(2) or root)
  end
  append(find, "-maxdepth", tostring(SETTINGS.repo_depth + 1))
  for _, name in ipairs(SETTINGS.skip) do append(find, "-name", name, "-prune", "-o") end
  -- -type d keeps repos with their own .git folder and leaves out worktrees, whose .git is a file.
  append(find, "-type", "d", "-name", ".git", "-prune", "-print")

  -- A root that is missing or unreadable stops the scan with find's message naming it. The result
  -- is named before the loop because Rex's Lua fails on must_exec(find).stdout:gmatch in a for.
  local found = must_exec(find)
  local items, stat = {}, { "/usr/bin/stat", "-f", "%m %N" }
  for git_dir in found.stdout:gmatch("[^\n]+") do
    local repo = dirname(git_dir)
    table.insert(items, {
      id = repo, title = basename(repo), subtitle = tilde(repo), icon = "folder",
    })
    table.insert(stat, git_dir .. "/index")
  end
  if #items == 0 then
    error("no git repos under " .. table.concat(SETTINGS.repo_roots, " or ")
      .. "; check repo_roots in workspace.lua", 0)
  end

  -- stat exits 1 when a new repo has no index yet; that repo keeps 0 and sorts last.
  local stamps, changed = exec(stat), {}
  for seconds, repo in stamps.stdout:gmatch("(%d+) ([^\n]+)/%.git/index") do
    changed[repo] = tonumber(seconds)
  end
  table.sort(items, function(a, b)
    local a_changed, b_changed = changed[a.id] or 0, changed[b.id] or 0
    if a_changed ~= b_changed then return a_changed > b_changed end
    return a.id < b.id
  end)
  for _, item in ipairs(items) do item.detail = changed[item.id] and ago(changed[item.id]) end
  return items
end

-- The main work tree of the repo holding dir, which git lists first, and the folder of each
-- branch that one of the repo's work trees has checked out.
local function worktrees(dir)
  local list = must_exec({ GIT, "worktree", "list", "--porcelain", "-z" }, dir)
  local tree_of, tree = {}, nil
  for line in list.stdout:gmatch("[^\0]+") do
    tree = line:match("^worktree (.+)") or tree
    local branch = line:match("^branch refs/heads/(.+)")
    if branch then tree_of[branch] = tree end
  end
  return list.stdout:match("^worktree ([^\0]+)"), tree_of
end

-- Picker items for repo's branches, here and on its remotes, the one committed to last first,
-- and the set of their names. An item says when its branch has a worktree in tree_of.
local function find_branches(repo, tree_of)
  local refs = must_exec({
    GIT, "for-each-ref", "--sort=-committerdate", "--format=%(refname)",
    "refs/heads", "refs/remotes",
  }, repo)
  local items, known = {}, {}
  for ref in refs.stdout:gmatch("[^\n]+") do
    local branch = ref:match("^refs/heads/(.+)") or ref:match("^refs/remotes/[^/]+/(.+)")
    if branch and branch ~= "HEAD" and not known[branch] then
      known[branch] = true
      table.insert(items, { id = branch, icon = "branch", detail = tree_of[branch] and "worktree" })
    end
  end
  return items, known
end

-- The GitHub page of a remote URL, https://github.com/OWNER/NAME, or nil when the URL is in none
-- of the forms GitHub gives for a repo: HTTPS, SSH's short form, and ssh://.
local function github_page(remote)
  local path = remote:match("^https://github%.com/(.+)$")
    or remote:match("^git@github%.com:(.+)$")
    or remote:match("^ssh://git@github%.com/(.+)$")
  path = path and path:gsub("%.git$", "")
  return path and path:match("^[^/]+/[^/]+$") and "https://github.com/" .. path
end

-- One field of `gh repo view --json` for repo, read with a jq filter. gh asks GitHub, which
-- takes about half a second.
local function gh_view(repo, field, filter)
  return trim(must_exec({ GH, "repo", "view", "--json", field, "--jq", filter }, repo).stdout)
end

-- repo's page on GitHub. An origin in one of GitHub's forms gives it at once. gh finds it for
-- any other repo, such as one whose origin names an SSH host alias.
local function github_url(repo)
  local origin = exec({ GIT, "remote", "get-url", "origin" }, repo)
  return origin.ok and github_page(trim(origin.stdout)) or gh_view(repo, "url", ".url")
end

-- repo's default branch on GitHub, or "" when it has none. A clone knows it as origin/HEAD. A
-- repo that was pushed to a new remote has no origin/HEAD, and gh is asked.
local function default_branch(repo)
  local head = exec({ GIT, "symbolic-ref", "refs/remotes/origin/HEAD" }, repo)
  if head.ok then return (trim(head.stdout):gsub("^refs/remotes/origin/", "")) end
  return gh_view(repo, "defaultBranchRef", '.defaultBranchRef.name // ""')
end

-- Program actions -----------------------------------------------------------------------------

-- The run of a verb that starts a program through open_in, in the focused pane's repo or, outside
-- one, its folder. field names the program's setting that holds the command line, and is command
-- when left out.
local function starts(open_in, field)
  return function(ctx, program)
    open_in(ctx, shell(work_dir(ctx), program[field or "command"]))
  end
end

-- A program's verbs, in menu order. Each becomes the action <program>_<suffix>, titled by its
-- title with %s standing for the program's title. A verb with needs appears only for programs
-- that set that field.
local PLACES = {
  {
    key = "n", suffix = "beside", title = "%s Beside", run = starts(open_beside),
    description = "Opens %s in a new pane right of the focused one, in its repo or, outside "
      .. "one, its folder.",
  },
  {
    key = "t", suffix = "tab", title = "%s in New Tab", run = starts(open_tab),
    description = "Opens %s in a new tab, in the focused pane's repo or, outside one, its folder.",
  },
  {
    key = "f", suffix = "float", title = "%s Float",
    run = starts(function(ctx, layout) open_float(ctx, layout, 0.1) end),
    description = "Opens %s in a floating pane over the tab, in the focused pane's repo or, "
      .. "outside one, its folder.",
  },
}

local AGENT_VERBS = {
  {
    key = "r", suffix = "resume", title = "Resume %s Beside…", needs = "resume",
    run = starts(open_beside, "resume"),
    description = "Opens %s's picker of past conversations in a new pane right of the focused one.",
  },
  {
    key = "p", suffix = "project", title = "%s in Project…",
    description = "Opens a picked repo in a new tab, %s on the left and a shell on the right.",
    run = function(ctx, agent)
      local repo = pick({
        title = "Open repo", placeholder = "Filter repos", items = find_repos(),
      })
      if repo == nil then return end
      local right = shell(repo)
      local sibling = dirname(repo) .. "/" .. SETTINGS.data_sibling:format(basename(repo))
      if exec({ "/bin/test", "-d", sibling }).ok then
        right = rex.layout.vertical(0.5, right, shell(sibling))
      end
      open_tab(ctx, agent_and_shell(repo, agent, right), basename(repo))
    end,
  },
  {
    key = "w", suffix = "worktree", title = "%s in Worktree…",
    description = "Opens a branch of the focused pane's repo in a new tab, in the branch's "
      .. "worktree, %s on the left and a shell on the right. A branch without a worktree gets a "
      .. "new one under .worktrees.",
    run = function(ctx, agent)
      local repo, tree_of = worktrees(focused_repo(ctx))
      local items, known = find_branches(repo, tree_of)
      local branch = pick({
        title = "Branch for the worktree", placeholder = "Filter branches, or type a new one",
        items = items, allow_other = true,
      })
      if type(branch) == "table" then branch = branch.text:match("^%s*(.-)%s*$") end
      if branch == nil or branch == "" then return end

      -- A branch that has a worktree opens there. Otherwise an existing branch is checked out,
      -- one that exists only on a remote gets a local branch that tracks it, and a new one starts
      -- from the repo's checked-out commit. For a worktree whose folder is gone, git says how to
      -- clear it.
      local dir = tree_of[branch]
      if dir == nil or not exec({ "/bin/test", "-d", dir }).ok then
        dir = repo .. "/.worktrees/" .. branch:gsub("/", "-")
        if known[branch] then
          must_exec({ GIT, "worktree", "add", dir, branch }, repo)
        else
          must_exec({ GIT, "worktree", "add", "-b", branch, dir }, repo)
        end
      end
      open_tab(ctx, agent_and_shell(dir, agent), basename(repo) .. " · " .. branch)
    end,
  },
  {
    key = "a", suffix = "ask", title = "Ask %s About Pane",
    description = "Opens %s beside the focused pane, asking what its output shows.",
    run = function(ctx, agent)
      local dir = work_dir(ctx)
      local text = pane_text(ctx)
      local path = trim(must_exec({ "/usr/bin/mktemp", "-t", "rex-pane" }).stdout)
      local file = check(io.open(path, "w"))
      file:write(text)
      file:close()
      local prompt = "The file " .. path .. " holds the text of my terminal pane, "
        .. "newest output last. Read it, then explain what happened and what I could do next. "
        .. "Change nothing until I say so."
      -- The prompt reaches the agent as one shell word.
      open_beside(ctx, shell(dir, agent.ask .. " '" .. prompt:gsub("'", "'\\''") .. "'"))
    end,
  },
}

-- Defines a program's actions from lists of verbs, and returns the program's entry for init.lua's
-- ⌘J tree: its key and its menu, a mode named after its title that holds { key, action } entries.
local function menu(program, category, keywords, ...)
  local entries = {}
  for _, verbs in ipairs({ ... }) do
    for _, verb in ipairs(verbs) do
      if verb.needs == nil or program[verb.needs] ~= nil then
        local name = program.name .. "_" .. verb.suffix
        rex.action({
          name = name,
          title = verb.title:format(program.title),
          description = verb.description:format(program.title),
          category = category,
          keywords = keywords .. " " .. program.name,
          run = function(ctx) verb.run(ctx, program) end,
        })
        table.insert(entries, { verb.key, name })
      end
    end
  end
  return { program.key, { name = program.title:lower(), verbs = entries } }
end

local agents, consoles = {}, {}
for _, agent in ipairs(SETTINGS.agents) do
  table.insert(agents, menu(agent, "Agents", "agent", PLACES, AGENT_VERBS))
end
for _, console in ipairs(SETTINGS.consoles) do
  table.insert(consoles, menu(console, "Consoles", "console repl", PLACES))
end

-- Repo actions --------------------------------------------------------------------------------

-- Defines an action in the Repo category. Its run gets the focused pane's repo, then ctx.
local function repo_action(action)
  local run = action.run
  action.category = "Repo"
  action.run = function(ctx) return run(focused_repo(ctx), ctx) end
  rex.action(action)
end

repo_action({
  name = "repo_lazygit", title = "Open lazygit", keywords = "repo git float",
  description = "Opens lazygit over the tab in the focused pane's repo; quitting it closes it.",
  run = function(repo, ctx)
    -- Rex closes the pane when lazygit exits, unless it failed within 250 ms, so a startup error
    -- stays on screen.
    local options = { cwd = repo, command = { "lazygit" } }
    open_float(ctx, rex.layout.block({ flavor = SHELL, options = options }), 0.05)
  end,
})

repo_action({
  name = "repo_editor", title = "Open in " .. SETTINGS.editor, keywords = "repo edit editor",
  description = "Opens the focused pane's repo in " .. SETTINGS.editor .. ".",
  run = function(repo) open("-a", SETTINGS.editor, repo) end,
})

repo_action({
  name = "repo_browser", title = "Open in Browser", keywords = "repo github browse remote web",
  description = "Opens the GitHub page of the focused pane's repo.",
  run = function(repo, ctx) browse(ctx, github_url(repo)) end,
})

repo_action({
  name = "repo_pull_request", title = "Open Pull Request",
  keywords = "repo github pr pull request web",
  description = "Opens the current branch's pull request, or GitHub's page for opening one. On the "
    .. "default branch, it opens the list of pull requests.",
  run = function(repo, ctx)
    local branch, page = current_branch(repo), github_url(repo)
    if branch == "" or branch == default_branch(repo) then return browse(ctx, page .. "/pulls") end
    -- The branch's newest pull request, open or not. gh prints nothing when there is none.
    local newest = must_exec({
      GH, "pr", "list", "--head", branch, "--state", "all", "--limit", "1",
      "--json", "url", "--jq", ".[0].url // empty",
    }, repo)
    local url = trim(newest.stdout)
    browse(ctx, url ~= "" and url or page .. "/pull/new/" .. percent_encode(branch))
  end,
})

repo_action({
  name = "repo_ci", title = "Open Actions", keywords = "repo github actions ci runs checks web",
  description = "Opens the GitHub Actions runs of the focused pane's branch, or of every branch "
    .. "when HEAD is detached.",
  run = function(repo, ctx)
    local branch, url = current_branch(repo), github_url(repo) .. "/actions"
    if branch ~= "" then url = url .. "?query=" .. percent_encode("branch:" .. branch) end
    browse(ctx, url)
  end,
})

repo_action({
  name = "repo_issues", title = "Open Issues", keywords = "repo github issues web",
  description = "Opens the GitHub issues of the focused pane's repo.",
  run = function(repo, ctx) browse(ctx, github_url(repo) .. "/issues") end,
})

return { agents = agents, consoles = consoles, repo_roots = SETTINGS.repo_roots }
