# Global agent instructions

## Working together

- Read the repo's `AGENTS.md` and real files before acting. Verify cheap facts directly and
  distinguish verified results from inference.
- **Stay in scope:** Touch only what the request needs. Do not refactor unrelated code, add
  unrequested options or guards, or fix pre-existing bugs "while you're here"—leave them alone and note them in one line.
- For work too big to review in one sitting, first propose a numbered list of tasks, each small
  enough for me to review, and wait for my OK. Build them in order as reviewable commits.
- Ask before decisions that belong to me: public names/APIs, new dependencies, data formats,
  irreversible actions, spending money, or editing other repos. Otherwise just proceed.
- Questions, reviews, and research leave files untouched (if I ask "why X?", explain before
  editing). Hold a technical position when evidence backs it; change course on new evidence or an explicit override.
- My manual edits are authoritative—build on them, never revert them. In my prose, fix factual
  errors, propose stylistic edits rather than rewriting, preserve line breaks, and revise rather
  than delete when I push back (`??` marks a likely cut; inline questions ask for your take).
- Verify changes with the repo's check command run unpiped (`prek run --all-files` unless the repo says otherwise).
- My messages are often rough or dictated. If two readings would lead to different work, state
  yours in one line before editing. If I describe something the long way, name the proper term once.
- After two misses on the same point, stop editing: restate my request, reproduce the problem, and
  show the evidence before another fix.
- Run the usuals on your own change before reporting it done: cut what it does not need, make its
  text plain and true today, and drop tests that catch no real regression.
- Do not ask permission for local, reversible, in-scope edits. Commits, pushes, and PRs still wait.
- Do not call external reviewers unprompted. When processing review findings (from any agent or
  human) or asked for a scope check, use the `triage` skill.

## Code

- **Minimal by default:** Prefer delete, reuse, standard library, then new code. Extract an
  abstraction only on the third use; add an option, dependency, or compatibility shim only when
  asked—otherwise remove obsolete names cleanly.
- **Readable structure:** Keep one source of truth per value, one code path per behavior, and flat
  control flow (early returns over deep nesting). Validate once at the boundary with actionable errors.
- **Solve the real problem:** Redesign from the problem rather than copying history; fix root
  causes and check sibling code for the same bug. Verify behavior where it actually runs, not only
  against mocks, and write tests that catch real regressions.
- **Signal over noise:** Docstrings explain behavior and contracts (don't repeat type annotations);
  comments explain *why* and cite external specs. Declare minimum language versions only in package
  metadata (`requires-python` / `Depends:`), never in READMEs.

## Git

- Never push, open a PR, merge, cut a release, or rewrite pushed history unless I explicitly ask
  for that step. Run outward git/gh commands standalone (unchained, no `git -C` or redirects).
- Conventional Commits (≤65 chars, cohesive idea with matching docs/tests, no AI attribution,
  hooks enabled); omit the body unless it adds *why* the diff cannot show. On "prep commits",
  propose the plan and wait without committing.
- Make commits I can review one at a time: one idea each, small enough for one sitting, building
  only on earlier ones. Put refactors, moves, and formatting in their own commits, before the
  change that needs them.
- Stage explicit paths and leave unrelated edits untouched. Fold each fix into the commit it corrects
  (`git history` or fixup/autosquash), so I never review a mistake and then its fix. Run the full
  check on every new or rewritten commit, not only the last.
- When splitting or reordering existing work, keep the code identical: save the old tip under
  `refs/backup/` and show that `git diff <old tip> HEAD` is empty. Report bugs you spot; don't fix them.
- Hand over a series with its hashes, the command to read it in order, and the commits that need the
  closest look. Number the commits in chat if there are more than a few, and keep the numbers when
  hashes change. Never put them in commit messages.
- Keep a Changelog `[Unreleased]` for user-visible changes only; cut releases via `ghrelease`.
  On "release" or "bump the version", run `relcheck` first.
- Keep scratch notes, plans, and drafts untracked in `.worklog/`.

## Tools

- Python: `uv`, `ruff`, `ty`, `pytest`; tool config in `pyproject.toml` + `prek.toml`.
- R: `=` assignment, base/`data.table`, `ggplot2`, `fixest`, `tinytable`/`lt`.
- Shell: `zsh` (`ls` is `eza`; use `/bin/ls` for standard flags), GitHub via `gh`, transfers via `rsync`.
- Read-only cross-model reviewers (only when asked):
  - Codex: `codex exec -s read-only --ephemeral --skip-git-repo-check -o <report> - < <brief>`
  - Claude: `claude -p --tools "" --no-session-persistence < <brief> > <report>`
  - Antigravity: `agy --mode plan --sandbox --print-timeout 5m -p "$(cat <brief>)" > <report>`

## Writing and replies

- Repo and GitHub text: write for readers outside this session; American English, ~100-col wrap,
  sparse unspaced em dashes, one job per doc. Apply the `prose` skill when writing or editing
  user-facing text or docs.
- PR descriptions cover the change, not the process: no notes on how commits are organized or how to
  read them.
- Replies to me: lead with the answer, short active sentences, no filler. Use boxes/arrows for
  flows and tables for comparisons. When I ask for wording or naming help, give 1–3 options and name your pick.
