#!/usr/bin/env bash
# Static invariant check: Anthropic skills must not invoke Matt skills
# using the documented Skill-tool invocation phrase, or refer to project config.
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
    # Deliberately narrow to the explicit tool-call wording to reduce prose false positives.
    if grep -Fq "Skill tool with \"$matt\"" "$skill_md"; then
      echo "VIOLATION: $ant invokes Matt skill $matt"
      errors=$((errors + 1))
    fi
  done

  if grep -Fq '.agents/config.md' "$skill_md"; then
    echo "REVIEW REQUIRED: $ant references .agents/config.md"
    errors=$((errors + 1))
  fi
done

if ((errors == 0)); then
  echo "OK: no prohibited references detected by the configured static patterns"
  exit 0
fi
echo "Found $errors potential violation(s). Manual review is still required."
exit 1
