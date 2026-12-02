#!/usr/bin/env bash
# Run one Antigravity (agy) worker non-interactively, read-only, and block until it finishes.
#
#   agy-worker.sh <label> ro <workdir> <prompt-file> [extra agy args...]
#   agy-worker.sh --resume <conversation-id> <label> ro <workdir> <prompt-file> [extra agy args...]
#
# Writes to ~/.cache/agent-workers/<timestamp>-<label>/:
#   prompt.md  the prompt sent
#   result.md  the worker's final message
#   log.txt    full JSON output and stderr
#   meta.txt   label, mode, workdir, conversation id, exit code
set -uo pipefail

resume_id=""
if [[ "${1:-}" == "--resume" ]]; then
  resume_id="$2"
  shift 2
fi

if [[ $# -lt 4 ]]; then
  sed -n '2,12p' "$0" >&2
  exit 2
fi

label="$1" mode="$2" workdir="$3" prompt_file="$4"
shift 4

# Only read-only runs. Plan mode plus the sandbox keeps agy from editing the workdir.
[[ "$mode" == "ro" ]] || { echo "agy-worker.sh supports only ro, got: $mode" >&2; exit 2; }
[[ -d "$workdir" ]] || { echo "workdir not found: $workdir" >&2; exit 2; }
[[ -f "$prompt_file" ]] || { echo "prompt file not found: $prompt_file" >&2; exit 2; }

run_dir="$HOME/.cache/agent-workers/$(date +%Y%m%d-%H%M%S)-${label//[^A-Za-z0-9_-]/_}"
mkdir -p "$run_dir"
cp "$prompt_file" "$run_dir/prompt.md"
echo "run_dir: $run_dir"

# One headless run of the unmodified agy CLI (a subagent, as the Antigravity terms permit).
# Never use --input-format stream-json to drive it turn by turn, and never reuse its OAuth token.
# agy does not read the prompt from stdin, and one argument is capped at 128 KiB,
# so a long prompt goes in as a pointer to its copy in the run directory.
if (( $(wc -c <"$prompt_file") <= 100000 )); then
  prompt="$(cat "$prompt_file")"
  args=()
else
  prompt="Read the file $run_dir/prompt.md and follow the instructions in it exactly. It is your whole task."
  args=(--add-dir "$run_dir")
fi

# With --sandbox, agy reads only its workspace: the workdir plus each --add-dir.
# The other workers can read any path, so prompts often name files outside the workdir.
# Add the folder of each existing absolute path that the prompt names outside the workdir.
workdir_real="$(realpath -e "$workdir")"
declare -A extra_dirs=()
while IFS= read -r path; do
  path="${path/#\~/$HOME}"
  path="$(sed -E 's/[.,:;]+$//' <<<"$path")"
  real="$(realpath -eq -- "$path" 2>/dev/null)" || continue
  [[ -d "$real" ]] || real="$(dirname -- "$real")"
  [[ "$real" == / || "$real" == "$workdir_real" || "$real" == "$workdir_real"/* ]] && continue
  extra_dirs["$real"]=1
done < <(grep -oE '(~|/)[A-Za-z0-9._+/~-]+' "$prompt_file" | sort -u)
for dir in "${!extra_dirs[@]}"; do
  args+=(--add-dir "$dir")
  echo "add-dir: $dir"
done

args+=("--print=$prompt" --mode plan --sandbox --output-format json)
[[ -n "$resume_id" ]] && args+=(--conversation "$resume_id")
cd "$workdir" || exit 2
agy "${args[@]}" "$@" >"$run_dir/log.txt" 2>&1
status=$?

json="$(grep -m1 '^{' "$run_dir/log.txt")"
conv_id="$(jq -r '.conversation_id // empty' <<<"$json" 2>/dev/null)"
agy_status="$(jq -r '.status // empty' <<<"$json" 2>/dev/null)"
jq -r '.response // empty' <<<"$json" 2>/dev/null >"$run_dir/result.md"
grep -q '[^[:space:]]' "$run_dir/result.md" || rm -f "$run_dir/result.md"
[[ $status -eq 0 && -n "$agy_status" && "$agy_status" != "SUCCESS" ]] && status=1
# agy can report SUCCESS with an empty response, for example after a blocked file read.
[[ $status -eq 0 && ! -f "$run_dir/result.md" ]] && { status=1; agy_status="${agy_status:-unknown} (empty response)"; }

{
  echo "label: $label"
  echo "mode: plan, sandbox"
  echo "workdir: $workdir"
  echo "session_id: ${conv_id:-$resume_id}"
  echo "agy_status: ${agy_status:-unknown}"
  echo "exit: $status"
} >"$run_dir/meta.txt"

cat "$run_dir/meta.txt"
echo "--- result ---"
cat "$run_dir/result.md" 2>/dev/null || { echo "(no result; see log tail)"; tail -30 "$run_dir/log.txt"; }
exit "$status"
