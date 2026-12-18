---
name: reviewer
description: Get a read-only second opinion on code, a diff, a PR, a plan, or a design from one outside model. Defaults to Claude Opus when invoked from Codex and GPT 6.2 Sol when invoked from Claude Code. Use only when the user invokes reviewer ($reviewer or /reviewer) or explicitly asks a supported outside model (Claude Opus, GPT Sol, GPT Astra, or Gemini Neon through agy) to review something, for example "review with astra". For a review from all three models, use council.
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
| GPT Astra | `~/code/dotfiles/skills/_workers/codex-worker.sh review-astra ro <workdir> <prompt-file> -m gpt-6.3-astra -c model_reasoning_effort="high"` |
| Gemini Neon (agy) | `~/code/dotfiles/skills/_workers/agy-worker.sh review-neon ro <workdir> <prompt-file> --model gemini-4-neon-high` |
| Claude Opus from Claude Code | Agent tool, `subagent_type: general-purpose`, `model: opus`, `effort: high`, `run_in_background: true`. |

- Use the invoking app's default unless the user names another reviewer.
- Use GPT Astra (GPT 6.3 Astra) only when the user asks for it, for example
  "review with astra". Otherwise GPT Sol stays the GPT reviewer.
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
- The files, the diff (`git diff <base>...HEAD`), or the PR number. For Gemini
  Neon, save the diff or commit to a file first and give its path: Neon has no
  shell, so it cannot run `git` or `gh`.
- The constraints and decisions that are already made, so that the reviewer does
  not argue them again.
- "Read-only. Do not edit files, commit, or push."
- For a review, state the decision the findings should inform (merge, leave
  draft, implement a plan) and the scope (full change or follow-up diff).
- For a targeted follow-up, include the prior findings to verify and ask the
  reviewer to check for regressions. For a fresh review, share the full scope
  and settled constraints without the prior findings. Keep earlier scores and
  verdicts out of either prompt.
- Ask for findings with a file and line (or a plan or design section), a short
  reason, and whether each finding blocks the stated decision. List out-of-scope
  ideas as follow-ups. For targeted checks, mark prior findings as resolved,
  still open, or unverified.
- Ask for one verdict for the stated decision and scope:
  - **Ready** when the evidence supports proceeding. Minor findings can remain.
  - **Needs changes** when a finding must be addressed first. Name the blocker.
  - **Insufficient evidence** when missing evidence prevents a decision and no
    blocker is established. Say what is missing and report any findings.
- Request a new score out of 10 only if the user asks for one.

## Report

Check each finding against the code before reporting it. Open the cited file
and re-run the relevant test. Report the round, its decision and scope, the
reviewer's verdict, and your verdict after checking the findings. In follow-up
rounds, say which prior findings are resolved, still open, or unverified, and
which findings are new. Report verified blockers, other findings, rejected
findings with reasons, and the in-scope fixes you recommend.

Include a score if the user requested one. When reporting a saved review,
keep any existing score verbatim and label it a legacy score.

Fix the findings you agree with. List good ideas outside the task as follow-ups.
