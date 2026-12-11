# Agent workers

Shared scripts for the `horsepower`, `reviewer`, and `council` skills. Each
script runs one outside AI CLI once, without interaction, and blocks until it
finishes. The calling agent runs it in the background and reads the result.

This folder is not a skill. It has no `SKILL.md`, and nothing links it into
`~/.claude/skills/`. The skills call the scripts by their path in dotfiles.

| Script | CLI | Read-only (`ro`) | Write (`rw`) |
| --- | --- | --- | --- |
| `codex-worker.sh` | OpenAI Codex (`codex exec`) | `read-only` sandbox | `workspace-write` sandbox, only `<workdir>`, no network |
| `claude-worker.sh` | Claude Code (`claude -p`) | Read, Grep, Glob, read-only git | also Edit and Write; other shell commands blocked |
| `agy-worker.sh` | Google Antigravity (`agy --print`) | `--mode plan --sandbox` | not supported |

`council.sh <workdir> <prompt-file>` runs Claude Opus, GPT 6.2 Sol, and Gemini 4
Neon in parallel in read-only mode at high effort and prints all three results. With
`--astra` first, GPT 6.3 Astra runs in place of GPT 6.2 Sol. The council skill uses
it in Claude Code and Codex.

`claude-worker.sh` passes `--permission-mode default`, because the user default
is `auto`, which would approve shell writes. It removes `ANTHROPIC_API_KEY` and
`ANTHROPIC_AUTH_TOKEN`, so that the run uses your subscription login and not API
billing. Do not add `--bare`: it skips the subscription login.

`agy-worker.sh` runs the unmodified `agy` CLI once, headless, which the
Antigravity terms permit (calling it as a subagent from another harness). Do
not drive it turn by turn with `--input-format stream-json`, and never use its
OAuth token outside `agy`: the terms forbid both. `agy` does not read the prompt
from stdin, so a prompt over 100 KB is sent as a pointer to `prompt.md`. With
`--sandbox`, `agy` can read only its workspace, so the script adds the folder of
each existing absolute path that the prompt names outside `<workdir>` with
`--add-dir`. A run that ends with an empty response counts as failed. Keep
**Enable Telemetry** off in `agy`'s `/config`, so that reviewed code is not used
for training.

```sh
<script> <label> <ro|rw> <workdir> <prompt-file> [extra CLI args...]
<script> --resume <session-id> <label> <ro|rw> <workdir> <prompt-file> [extra CLI args...]
```

Run a script with no arguments to print its usage. Each run writes
`prompt.md`, `result.md`, `log.txt`, and `meta.txt` to
`~/.cache/agent-workers/<timestamp>-<label>/`. The session id for `--resume` is
in `meta.txt`.

## Requirements

- [Codex CLI](https://developers.openai.com/codex/cli), signed in (`codex login`).
- Claude Code (`claude`), signed in with your own subscription.
- Antigravity CLI (`agy`), signed in with a personal Google account.
- Bash, git, and `jq`.

## Scope and safety

These scripts are for an agent on your own machine, started by you, with your
own sign-ins.

- Do not run them in CI for a public repository. OpenAI's
  [CI/CD auth guide](https://developers.openai.com/codex/auth/ci-cd-auth) says
  not to use ChatGPT-managed auth for public or open-source repositories. Use an
  API key for automation.
- Treat `~/.codex/auth.json` like a password. Never commit it or copy it to
  another machine.
- `codex-worker.sh` never passes `--dangerously-bypass-approvals-and-sandbox` or
  `danger-full-access`. Keep it that way.
- Several Codex workers at once share one sign-in. If runs fail with
  `token_invalidated`, run one worker at a time or use an API key
  ([openai/codex#26303](https://github.com/openai/codex/issues/26303)).
