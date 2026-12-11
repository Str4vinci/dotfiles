#!/usr/bin/env bash
# Run all three council reviewers in parallel in read-only mode and wait for them.
#
#   council.sh [--astra] <workdir> <prompt-file>
#
# Claude Opus, GPT 6.2 Sol, and Gemini 4 Neon all get the same prompt and run at high effort.
# --astra runs GPT 6.3 Astra in place of GPT 6.2 Sol.
# Prints each reviewer's meta and result block. The exit code is the number of reviewers
# that failed (0 = all succeeded). Each run directory is in ~/.cache/agent-workers/.
set -uo pipefail

gpt_model=gpt-6.2-sol gpt_name="GPT Sol"
if [[ "${1:-}" == --astra ]]; then
  gpt_model=gpt-6.3-astra gpt_name="GPT Astra"
  shift
fi

if [[ $# -ne 2 ]]; then
  sed -n '2,9p' "$0" >&2
  exit 2
fi

workdir="$1" prompt_file="$2"
here="$(cd "$(dirname "$(readlink -f "$0")")" && pwd)"
out="$(mktemp -d "${TMPDIR:-/tmp}/council.XXXXXX")"

"$here/claude-worker.sh" council-claude ro "$workdir" "$prompt_file" \
  --model opus --effort high >"$out/claude.txt" 2>&1 &
p1=$!
"$here/codex-worker.sh" council-gpt ro "$workdir" "$prompt_file" \
  -m "$gpt_model" -c 'model_reasoning_effort="high"' >"$out/gpt.txt" 2>&1 &
p2=$!
"$here/agy-worker.sh" council-neon ro "$workdir" "$prompt_file" \
  --model gemini-4-neon-high >"$out/neon.txt" 2>&1 &
p3=$!

failed=0
for pair in "Claude Opus:$p1:claude" "$gpt_name:$p2:gpt" "Gemini Neon:$p3:neon"; do
  IFS=: read -r name pid file <<<"$pair"
  wait "$pid" || failed=$((failed + 1))
  echo "=================== $name ==================="
  cat "$out/$file.txt"
  echo
done
rm -rf "$out"
exit "$failed"
