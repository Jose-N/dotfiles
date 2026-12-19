# Global instructions

## Cross-repo work

- Before editing files in a repository other than the session's current
  workspace, move the session to that repository's root (session.move)
  so the target repo's AGENTS.md and project config apply. Confirm the
  move with me first.
- Exception: a one-shot change to <= 2 files may be done inline with
  absolute paths — but only after reading that repo's AGENTS.md (if it
  exists) and following it as binding rules.
- After the work, offer to move the session back.

## Subagent delegation

- Broad discovery — searching, auditing, or scanning anything that will
  touch more than ~5 files or an entire repo: delegate to the `explore`
  subagent instead of reading inline; ask for a summary plus file:line
  pointers.
- Independent multi-part tasks (several unrelated files/repos/subtopics):
  launch one `general` subagent per part in parallel, then merge.
- Bounded mechanical jobs (renames, conversions, format passes,
  verification passes): run as a subagent with an explicit finish
  criterion.
- Do everything inline when the target files are already known or the
  task is < ~3 tool calls.
- Never let two subagents edit overlapping files in the same round.
- A subagent sees only the delegation prompt: restate the goal, paths,
  and conventions in every delegation.
