#!/usr/bin/env bash
# Basic invariant check: Anthropic skills must not invoke Matt skills
# or refer to the project config file.
set -euo pipefail

SKILLS_DIR="${1:-dist/skills}"
[[ -d "$SKILLS_DIR" ]] || { echo "Không có $SKILLS_DIR — chạy build.sh trước"; exit 1; }

MATT_SKILLS="grill-with-docs domain-modeling to-spec to-tickets implement tdd code-review diagnosing-bugs improve-codebase-architecture unified-setup"
ANT_SKILLS="docx pdf pptx xlsx webapp-testing mcp-builder"
errors=0

for ant in $ANT_SKILLS; do
  skill_md="$(find "$SKILLS_DIR" -path "*/$ant/SKILL.md" -print -quit 2>/dev/null || true)"
  [[ -n "$skill_md" && -f "$skill_md" ]] || continue
  for matt in $MATT_SKILLS; do
    if grep -Eiq "Skill tool with[[:space:]]+[\"']?$matt|\\b$matt\\b" "$skill_md"; then
      echo "POTENTIAL VIOLATION: $ant references $matt"
      errors=$((errors + 1))
    fi
  done
  if grep -Fq '.agents/config.md' "$skill_md"; then
    echo "VIOLATION: $ant references .agents/config.md"
    errors=$((errors + 1))
  fi
done

if ((errors == 0)); then
  echo "OK: no prohibited references detected (static grep only)"
  exit 0
fi
echo "Found $errors potential violation(s). Review manually; grep can produce false positives."
exit 1
