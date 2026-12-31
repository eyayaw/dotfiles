---
name: prose
description: Review and edit prose for accuracy, clarity, and natural voice. Use for a prose check, "unslop", or writing polish.
argument-hint: "[paths, commit range, or text]"
---

Review or edit the specified text, paths, or commit range (default: uncommitted text changes; when
applied within another task, limit scope to the text that task touched). Unless asked for a review
or prose check only, edit files in place and never commit. Stay within the requested scope; for a
broad pass across many files, calibrate on one file with the user first.

1. **Understand first.** Read the whole piece and enough surrounding context to understand the
   reader, the job, and the facts. Use surrounding or sibling files for context, never as a prose
   template if they are poorly written. Note where the author's real voice already shows up so
   edits align with it rather than flattening everything into a generic tone.
2. **Verify facts and logic.** Check non-trivial claims against primary sources you can access
   (code, config, data, tables, cited work). Flag claims whose source isn't available rather than
   guessing. Keep citations for external specs, and keep check dates only on live or mutable
   observations (never static RFCs, closed bugs, or stdlib docs). Re-read your edits to make sure
   tightening did not blur scope, drop qualifiers, or lose citations or breaking-change names.
   - *Precision drift:* don't flatten `"In 36 of 43 postings, salary appears only in body text"`
     into `"Most postings omit structured salary"`, and don't drop a spec URL when removing its check date.
3. **Cut what doesn't serve the reader.** Cut empty filler, obvious defaults or what the code or
   interface already shows, unintentional duplication across files, internal jargon or
   implementation trivia in user-facing text, bullet walls where a plain paragraph reads better,
   and chat-session leftovers ("as discussed", "moved here", private paths or owner-only context)
   in standalone text. Keep history where history is the job (changelogs, commits, PRs) and keep
   exact-term repetition where rotating synonyms blurs meaning.
4. **Write plainly, not performatively.** Diagnose why a passage sounds off instead of hunting
   banned words or swapping punctuation mechanically. Avoid both **performing sophistication**
   (inflated abstractions, forced contrasts, naming feelings instead of concrete mechanisms) and
   **performing brevity** (cramped phrasing, dropped articles, awkward verbs or subjects built just
   to dodge passive voice). Look across sections and sibling files, not just one sentence at a
   time: catch repeated sentence frames, verb or opener monoculture, and mechanical cadences that
   look harmless singly but read machine-generated in aggregate (and note when a test or rule is
   forcing the pattern).
   - *Too polished:* `"Delivers a robust substrate for multi-board discovery"` -> `"Fetches
     postings from multiple job boards in one format"`
   - *Too terse:* `"A record has no salary, because the API carries none."` -> `"The API does not
     return salaries, so salary fields are omitted."`
5. **Restraint and author voice.** Only change what solves a real problem for the reader. If the
   text is already solid, say so and stop. Treat sentences the user wrote (and existing prose when
   authorship is unclear) as authoritative: fix factual errors and clear typos, preserve their line
   breaks, propose stylistic edits rather than silently overwriting their voice, and honor inline
   markers or questions as draft cues. Match the target format's wrapping (don't hard-wrap flowing
   prose or GitHub Releases).

Report concisely, grouped by pattern and ranked by leverage (with verbatim quotes and `file:line`
for files): factual and logical errors first, then prose patterns, followed by what is already
working or worth skipping, plus any unverified claims or non-obvious calls left alone.
