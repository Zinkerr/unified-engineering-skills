#!/usr/bin/env bash
# Compare built skill files against the matching upstream cache copies.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SKILLS_DIR="${1:-$ROOT/dist/skills}"
CACHE="${XDG_CACHE_HOME:-$HOME/.cache}/unified-engineering-skills"

[[ -d "$SKILLS_DIR" ]] || { echo "Không có $SKILLS_DIR"; exit 1; }
[[ -d "$CACHE" ]] || { echo "Cache chưa tồn tại — chạy build.sh trước"; exit 1; }

drift=0
while IFS= read -r -d '' skill_md; do
  name="$(basename "$(dirname "$skill_md")")"
  [[ "$name" == "unified-setup" ]] && continue

  upstream_md=""
  for upstream in "$CACHE/mattpocock_skills" "$CACHE/anthropics_skills"; do
    for candidate in "$upstream/$name/SKILL.md" "$upstream/skills/$name/SKILL.md" "$upstream/document-skills/$name/SKILL.md"; do
      if [[ -f "$candidate" ]]; then upstream_md="$candidate"; break 2; fi
    done
    if [[ -z "$upstream_md" ]]; then
      upstream_md="$(find "$upstream" -type f -path "*/$name/SKILL.md" -print -quit 2>/dev/null || true)"
      [[ -n "$upstream_md" ]] && break
    fi
  done

  if [[ -z "$upstream_md" ]]; then
    echo "MISSING: $name không tìm thấy trong cache"
    drift=$((drift + 1))
    continue
  fi
  if ! diff -q "$skill_md" "$upstream_md" >/dev/null 2>&1; then
    echo "DRIFT: $name"
    diff -u "$upstream_md" "$skill_md" | head -20 || true
    drift=$((drift + 1))
  fi
done < <(find "$SKILLS_DIR" -name SKILL.md -type f -print0)

if ((drift == 0)); then echo "OK: mọi skill upstream đang build giống bản cache"; fi
exit "$drift"
