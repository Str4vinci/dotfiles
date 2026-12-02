---
name: reviewer
description: Get a read-only second opinion on code, a diff, a PR, a plan, or a design from one outside model. Defaults to Claude Opus when invoked from Codex and GPT 6.2 Sol when invoked from Claude Code. Use only when the user invokes reviewer ($reviewer or /reviewer) or explicitly asks a supported outside model (Claude Opus, GPT Sol, or Gemini Neon through agy) to review something. For a review from all three models, use council.
---

# Reviewer: one outside model, read-only

One delegate reviews the work. It does not change files. You check its findings
and report them. For a review from all three models, use `/council`.

## Before the review

Address outstanding PR comments, fix known issues, and run the relevant checks.
Do not hold back known fixes for the reviewer to find.

## Pick the reviewer

| Reviewer | How to start it |
| --- | --- |
| Claude Opus from Codex (default) | `~/code/dotfiles/skills/_workers/claude-worker.sh review-claude ro <workdir> <prompt-file> --model opus --effort high` |
| GPT Sol (default from Claude Code) | `~/code/dotfiles/skills/_workers/codex-worker.sh review-gpt ro <workdir> <prompt-file> -m gpt-6.2-sol -c model_reasoning_effort="high"` |
| Gemini Neon (agy) | `~/code/dotfiles/skills/_workers/agy-worker.sh review-neon ro <workdir> <prompt-file> --model gemini-4-neon-high` |
| Claude Opus from Claude Code | Agent tool, `subagent_type: general-purpose`, `model: opus`, `effort: high`, `run_in_background: true`. |

- Use the invoking app's default unless the user names another reviewer.
- In Codex, start the script with `exec_command` and a short `yield_time_ms`,
  then poll with `write_stdin` until it finishes. Use sandbox escalation for
  the worker's network access when required.
- In Claude Code, run scripts through Bash with `run_in_background: true` and
  a `timeout` of at least 1800000 ms.
- Gemini Neon can read only files under `<workdir>` or under absolute paths
  written in the prompt. Give the full path of each file outside `<workdir>`.
- If the reviewer cannot start (CLI missing, not logged in, model not listed),
  tell the user. Do not put a different model in its place.
- The run directory is `~/.cache/agent-workers/<ts>-<label>/`. See
  `~/code/dotfiles/skills/_workers/README.md`.

## The prompt

Write the prompt to a file, for example `/tmp/review-<topic>.md`. The reviewer
does not see this conversation, so the prompt must stand alone:

- What to review and why it matters.
- The files, the diff (`git diff <base>...HEAD`), or the PR number.
- The constraints and decisions that are already made, so that the reviewer does
  not argue them again.
- "Read-only. Do not edit files, commit, or push."
- The answer format: findings as `file:line` with severity and a one-line
  reason. For a code review, end with a last line `Score: N/10`.

## Report

Check each finding against the code before you report it: open the cited
`file:line` and re-run the test. Then give the user the real findings, the ones
you rejected with a one-line reason each, and the fixes you recommend. Fix the
ones you agree with. Keep the scope small: list good ideas outside the task as
follow-ups. Do not do them.
