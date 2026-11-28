#!/usr/bin/env bash
# Estimate metadata tokens. This is a chars/4 heuristic, not an exact tokenizer.
set -euo pipefail

SKILLS_DIR="${1:-dist/skills}"
BUDGET="${2:-3500}"
[[ -d "$SKILLS_DIR" ]] || { echo "Không có $SKILLS_DIR — chạy build.sh trước"; exit 1; }

total=0
while IFS= read -r -d '' skill_md; do
  fm="$(awk 'BEGIN{n=0} /^---[[:space:]]*$/{n++; if(n==2) exit; next} n==1{print}' "$skill_md")"
  chars="$(printf '%s' "$fm" | wc -m | tr -d ' ')"
  tokens=$(( (chars + 3) / 4 ))
  name="$(basename "$(dirname "$skill_md")")"
  printf "  %-42s ~%d tokens\n" "$name" "$tokens"
  total=$((total + tokens))
done < <(find "$SKILLS_DIR" -name SKILL.md -type f -print0)

agents_file="$(dirname "$SKILLS_DIR")/AGENTS.md"
if [[ -f "$agents_file" ]]; then
  chars="$(wc -m < "$agents_file" | tr -d ' ')"
  tokens=$(( (chars + 3) / 4 ))
  printf "  %-42s ~%d tokens\n" "AGENTS.md" "$tokens"
  total=$((total + tokens))
fi

echo
echo "Tổng: ~$total tokens (budget: $BUDGET)"
if ((total > BUDGET)); then
  echo "OVER BUDGET — cân nhắc hạ profile"
  exit 1
fi
echo "OK"
