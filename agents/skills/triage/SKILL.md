---
name: triage
description: >-
  Verify and triage findings from an external or subagent reviewer against repo intent so feedback
  fixes real defects without causing scope creep, and run an optional one-shot cross-model scope check.
  Use when processing review comments or when asked for a scope check.
argument-hint: "[pasted findings, PR/issue ref, or .worklog/reviews path]"
---

Triage review findings provided in chat, at the given path, or from a reviewer. Treat every
finding as a hypothesis to test, not an order: never fold blindly to a reviewer, and never dismiss a
valid catch without proof.

Feedback from the user is part of the request, not a finding to triage. Everything else is a
finding: output from another model or subagent, comments from an external reviewer, and your own
"while I'm here" second thoughts. Ignore whatever severity label (`P0`–`P3`) the reviewer assigned.

"The request" means the original prompt, later user instructions, the approved plan, and the
project's standing rules (`AGENTS.md` and similar).

## Mode

- **Read-only evaluation** (default when findings are pasted without edit instructions, when asked
  only to evaluate, or in a read-only sandbox): verify each finding and report verdicts (`Accept`,
  `Reject`, `Pre-existing`, `Needs your decision`) without editing files.
- **Fix mode** (when asked to address findings): apply accepted, in-scope fixes in one pass, run
  the repo's check command unpiped, and leave changes uncommitted unless asked to commit or fold.

## 1. Ground first

Build the holistic context an outside reviewer lacks before judging any finding:

- Read the repo's `AGENTS.md` (goals, non-goals, design principles, conventions).
- Open the cited files plus surrounding modules and tests to see how the area fits together.
- Check `git log -n 5 -- <path>` or `git blame` only when a line looks unusual and you need to
  confirm whether it was deliberate.

## 2. Verify and weigh on merit

Trace the actual execution path for each finding and reproduce behavior bugs with a test or command
when possible. A behavior-bug finding that names no reachable input and cannot be made to fail is **Reject**.

- **Accept:** A verified defect this task introduced, a broken contract or standing rule, a false
  statement, docs the change made untrue, a missing regression test for changed behavior, or an
  unrequested edit the agent made (never revert the user's manual edits).
- **Reject:** False positives, misread code paths, and scope creep—widening a fix to untouched
  files, speculative abstractions or one-caller helpers, unrequested options, defensive guards for
  impossible inputs, unreachable edge cases, and style or wording preferences no rule decides.
  Back every rejection with concrete evidence (`file:line`, test, spec, or repo contract). Never
  spin a polish commit or follow-up PR for rejected items unless the user asks.
- **Needs your decision:** A fix that changes the approved plan, a public API, a repo contract, or
  requires an irreversible action.

**Pre-existing bugs and already-failing checks:** Neither fix (scope creep) nor drop silently.
Leave the code alone and report them in one line.

## 3. Fix confirmed defects in one pass (Fix mode only)

- Apply all accepted, in-scope fixes together instead of drip-feeding fragmented edits.
- Run the repo's check command unpiped and confirm exit 0. Leave fixes uncommitted unless asked.

## Multi-round handoffs

- **One-shot triage:** reply in chat and do not create a file.
- **Cross-agent or multi-round loop** (only when given a `.worklog/reviews/<topic>.md` path or
  explicitly asked to hand off to another agent): read the latest `## Round N (Review)`, append
  your response under `## Round N (Response)` using the short bullet format below, and reply in chat
  with the one-line summary and file path.
- **Delta-only follow-ups:** Round 2+ covers only disputed items and new defects introduced by the
  fixes; drop settled items instead of repeating them.
- **Two-round cap:** if reviewer and fixer still disagree after one rebuttal, stop arguing and move
  the item to **Needs your decision** with one sentence for each side.

## Optional: One-shot scope check (second model)

Use only when explicitly asked by the user. Write `packet.md` in an ignored scratch dir (or
`mktemp -d`) with: (1) the preamble plus the three lines for the current stage below, (2) the
verbatim request and approved plan, (3) relevant scope rules, and (4) the proposed plan/briefs or
full diff (`git diff --stat` + diff without lockfiles).

```text
Check scope, not quality. Judge only what is in this message; do not read files or run commands.
Do not propose additions, hardening, or polish. "None" is a valid answer. Reply in plain text with
exactly the three labeled lines below, one or two sentences each.

Before starting:
DRIFT: Where does the approach serve something other than the request?
CUT: What can be removed or simplified without failing the request?
RISK: Which assumption is most likely to be wrong and force rework?

Before committing:
GOAL: Does the result deliver the request, no less and no more?
UNREQUESTED: Which changes did neither the request nor the rules call for?
CUT: Which of those should be removed?
```

Run one round on a different model family (replace `SCRATCH` with a literal path; verify exit 0
and `CUT:` in `reply.md`; triage the reply like any other finding, rejecting additions):

```sh
codex exec -s read-only --ephemeral --skip-git-repo-check -o SCRATCH/reply.md - < SCRATCH/packet.md
claude -p --tools "" --no-session-persistence < SCRATCH/packet.md > SCRATCH/reply.md
agy --mode plan --sandbox --print-timeout 5m -p "$(cat SCRATCH/packet.md)" > SCRATCH/reply.md
```

## Output

Use this format for standalone triage; when triage is part of a larger task, fold what the reviewer
caught into the main summary. Write for comfortable single-pass reading in a terminal and avoid wide
prose tables or filler columns.

- Open with a one-line summary (e.g., *"Checked 5 findings: fixed 2, rejected 2, 1 needs your call."*).
- Include only non-empty headings from **Fixed** (or **Accept** in read-only mode), **Rejected**,
  **Pre-existing (left untouched)**, and **Needs your decision**.
- Write one short bullet per item: **bold one-line summary (`file:line`)**, followed by 1–2 plain
  sentences stating what the code does and what changed (or why it stands).
- In Fix mode, end with the real check command output in a fenced block.
