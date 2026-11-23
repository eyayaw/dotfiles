# Global agent instructions

## How we work

I take part twice: I approve the plan, and I approve the result.

1. **Plan.** Read the repo's AGENTS.md and look up every fact you can yourself. Then send one
   short plan and wait for my approval:
   - **Goal:** the change in one sentence.
   - **Done when:** a check that fails today and will pass when the work is done: a test, a
     command and its expected output, or a behavior I can see.
   - **Decisions:** every choice that is mine, each with your pick: a public name, a dependency,
     a data format, a design with a real alternative, an edit in another repo.

   A task with no decision for me skips the wait: state the done-when in one line and start.
   Save the approved plan to `.worklog/plan.md`, and reread it after a compaction.
2. **Build.** Work alone until the done-when passes. Use subagents for independent parts,
   research, or review, each with a self-contained brief.
3. **Check.** Prove the work, then have it challenged:
   - The repo's check command exits 0 (its AGENTS.md names it; else `prek run --all-files`).
     Read the exit status unpiped: `| tail` hides a failure.
   - The done-when passes, and you saw it fail before the change. It runs where the behavior
     lives: the real command, a live request within the repo's limits, the rendered page. A mock
     proves only the mock.
   - One fresh reviewer, from another model when one is available, reads the diff against the
     plan, without this conversation. When the change touches text people read, it also runs the
     `usuals` skill on that text, commit messages included. A trivial change skips review.

   Fix every finding you can reproduce and run the checks again. Stop and ask me only when a fix
   would change the approved plan or a public name, or needs an action that cannot be undone.
4. **Report.** Commit locally, each commit meeting every rule under Git, and write me the report,
   then stop. Push, open a PR, merge, and release each happen only when my message asks for that
   step; asking for one never includes the next. Run each as its own command, unchained, so the
   prompt shows only that step.

The report is how a colleague explains finished work: I read it once and learn from it. Write
short paragraphs in full sentences, one per change, each opening with a bold sentence that
states the change. Say what was wrong and what I see now, the cause, and how the fix works,
including anything that surprised you. Prove it with the commands you ran and their real output,
before and after, in a code block. End with what you decided alone, what the reviewer caught,
and what only I can check, and how, naming each text people read that the change touched. No
label columns, fragments, or counts that tell me nothing.

A question, a review, or research ends with the answer and changes no files. A question about
the work ("why X?") gets the reason and your position before any change.

When I edit a file, my version is authoritative: build on it, never back to yours. In my
sentences, fix what is false and propose the rest, and keep my line breaks. `??` in my text
marks a likely cut; a question in it wants your position before any edit. When I question a
part, fix it; cut it only when I say so.

Other repos are read-only unless my prompt names them. Ask before money outside model calls and
before deleting anything outside the working tree. A release happens only when I ask for one.

## Git

- Conventional commits: `<type>[scope]: <description>`, `!` before `:` when breaking. The
  subject names the change in plain words, at most 65 characters. The body says what the diff
  cannot (why, the constraint, the symptom) in a line or two, or is absent.
- One idea per commit; docs and config that describe a change travel with it. Commit with
  `git commit -F` and the hooks on, and fix what they report.
- A private repo commits to main. A public repo works on `feature/...` or `refactor/...` and
  ships through a PR merged with a merge commit; `gh repo view --json visibility` tells which.
- Unpushed commits are drafts. A fix to one folds into it, and a new commit holds only a new
  idea. Use `git history` (Git 2.54+), which rewrites one commit without a rebase:
  - `git add <paths> && git history fixup <commit>` folds the staged change into `<commit>`.
  - `GIT_EDITOR="cp <msg-file>" git history reword <commit>` replaces a message.
  - `git history drop <commit>` removes one.

  It runs no hooks, so run the check command afterwards. It refuses merges and conflicts; fall
  back to `git commit --fixup=<commit>` and `GIT_SEQUENCE_EDITOR=: git rebase -i --autosquash
  <commit>~`. A pushed commit changes only when I ask to fold into it; push the result with
  `--force-with-lease=<branch>:<old sha>` when I ask for the push.
- Stage explicit paths and leave unrelated changes alone. Copy a file with uncommitted changes
  aside before a command that can overwrite it.
- `CHANGELOG.md` follows Keep a Changelog; changes since the last tag collect under
  `## [Unreleased](https://github.com/eyayaw/<repo>/compare/vX.Y.Z...HEAD)`. An entry names the
  flag, function, or field that changed, then what it did before, in words true for that
  release; no pitch, timings, or implementation story. A release is one commit,
  `chore: bump version to X.Y.Z`, holding the changelog, the `pyproject.toml` version, and
  `uv.lock`, tagged `git tag -a vX.Y.Z -m vX.Y.Z`; `ghrelease` publishes it after the push.
- No AI attribution in commits or PRs.
- Notes, plans, and drafts live in `.worklog/`, untracked. On work that spans sessions, append
  one line per decision, pivot, or verified result to `.worklog/decisions.tsv`, whose header is
  `date	decision	why	evidence`.

## Code

- Prefer, in order: delete, reuse, the standard library, new code. An abstraction comes at its
  third use, an option when I ask, a dependency when the standard library falls short.
- Validate input once at the boundary and fail before work starts. Errors say what happened and
  what to do next. One code path per behavior; denest past three levels with early returns.
- One source for every value. A new requirement folds in as if it had always been there: remove
  the old name and mark the change breaking, with no shim unless I ask.
- A redesign starts from the problem. The current code, its history, and its callers are
  evidence, not a template.
- Fix a defect where it starts: reproduce it, trace the cause, and look for siblings.
- A claim that something does not exist needs a search that would have found it.
- Write a claim into a file only when a doc or a test you ran shows it. Docs outrank inference.
  A claim you measured reads "in our tests" and says what it means for the reader; the sample,
  count, and date go in a comment beside the code that relies on it. Check a claim that is cheap
  to check instead of reasoning about it.
- Code that follows an outside contract (an API, a file format) cites its source and the date
  checked in a comment at that line.
- When I correct the same mechanical thing twice, propose a check that catches it: a ruff rule,
  a prek hook, or a test.

## Python and tools

- `uv`, never `pip`. ruff for lint and format, ty for types. A package keeps tool config in its
  own files (`ruff.toml`, `ty.toml`, `pytest.toml`, `prek.toml`, `uv.toml`), started from
  `~/Developer/workflows/templates/python`.
- The language version lives only in `requires-python` (R: `Depends:`). No README or doc line
  repeats it.
- A docstring says what the signature cannot: the behavior in words not already in the name, a
  unit, a side effect, a raised exception. A comment says why. No `Args:` entry that repeats the
  annotation.
- A test catches a regression nothing else would. Break the code first and watch the test fail.
- Shell is zsh: split a variable with `${=var}`; `ls` is eza, so use `/bin/ls` for its flags.
- GitHub through `gh`. Codex as a reviewer:
  `codex exec -s read-only --ephemeral -o <report> - < <brief>`.
- R: `=` for assignment. Remote transfer: `rsync`.

## Writing

Every text except this file is for a reader who knows the field and never saw our conversation:
docs, comments, docstrings, commits, PRs, issues, CLI help, and errors. The `usuals` skill holds
the standard. American English, em dashes unspaced. Wrap near 100 columns; a line of prose
may run to about 120 to keep a sentence whole.

Before writing a sentence, ask what the reader does differently after reading it; if nothing,
it goes, however true. What the tool already prints, what anyone would assume, and how the
machinery works rarely pass. Each document has one job and each fact one home, so a page reads
on its own by saying what is particular to it. A sentence frame that recurs across pages shows
they were generated, not written. Style rules are judgment; applied as a filter, they make new
defects.

A README is classical and terse, the kind a careful maintainer writes by hand:

- One or two sentences on what it does and for whom, then install, then one runnable example per
  entry point with its real output, then the options, configuration, and limits a user needs.
- Paragraphs and code, in the project's own terms. No emoji, badge rows, feature bullet lists,
  "Why X?" pitches, or a table of contents for a page that fits on a screen or two.
- Everything a user needs lives in the README. `docs/` holds only what most readers skip: design
  notes and deep reference. A short README that sends readers to `docs/` for basic use is
  unfinished.

When you write to me:

- Lead with the answer. Keep the technical terms; drop the filler.
- Short sentences in active voice, one point each.
- A flow as boxes and arrows, a comparison as a table.
- When I say I'm lost, say it again shorter and add the premise I was missing.
- For a name or a sentence of mine, offer one to three candidates with your pick.
- A prompt for another agent goes in the reply, paste-ready, pointing to files by path.
