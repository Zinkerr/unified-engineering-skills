#!/usr/bin/env bash
# Verify that the built distribution contains expected third-party license files.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DIST="${1:-$ROOT/dist}"
[[ -d "$DIST/skills" ]] || { echo "Không có $DIST/skills — chạy build.sh trước"; exit 1; }
errors=0

# If any known Matt skill is included, the upstream MIT license must accompany the build.
MATT_SKILLS="grill-with-docs domain-modeling to-spec to-tickets implement tdd code-review diagnosing-bugs improve-codebase-architecture"
for name in $MATT_SKILLS; do
  skill_md="$(find "$DIST/skills" -path "*/$name/SKILL.md" -print -quit 2>/dev/null || true)"
  if [[ -n "$skill_md" ]]; then
    if [[ ! -f "$DIST/THIRD_PARTY_NOTICES/Matt-Pocock-MIT-LICENSE.txt" ]]; then
      echo "MISSING: Matt Pocock MIT license"
      errors=$((errors + 1))
    fi
    break
  fi
done

# Anthropic skills must retain an Apache 2.0 LICENSE.txt alongside each copied skill.
for name in docx pdf pptx xlsx webapp-testing mcp-builder; do
  skill_md="$(find "$DIST/skills" -path "*/$name/SKILL.md" -print -quit 2>/dev/null || true)"
  [[ -n "$skill_md" ]] || continue
  dir="$(dirname "$skill_md")"
  license="$dir/LICENSE.txt"
  if [[ ! -f "$license" ]] || ! grep -Fq "Apache License" "$license" || ! grep -Fq "Version 2.0" "$license"; then
    echo "INVALID/MISSING: $name/LICENSE.txt is not verified Apache 2.0"
    errors=$((errors + 1))
  else
    echo "OK: $name Apache-2.0 license retained"
  fi
done

[[ -f "$DIST/THIRD_PARTY_NOTICES/README.md" ]] || { echo "MISSING: THIRD_PARTY_NOTICES/README.md"; errors=$((errors + 1)); }
[[ -f "$DIST/THIRD_PARTY_NOTICES/UPSTREAMS.lock" ]] || { echo "MISSING: upstream revision manifest"; errors=$((errors + 1)); }

if ((errors > 0)); then
  echo "License verification failed: $errors issue(s)"
  exit 1
fi
echo "OK: distribution contains the expected third-party notices"
