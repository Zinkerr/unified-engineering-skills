#!/usr/bin/env bash
# Compare complete built skill directories against cached upstream directories.
# An opt-in extension is accepted only when it matches the exact appended text.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SKILLS_DIR="${1:-$ROOT/dist/skills}"
CACHE="${XDG_CACHE_HOME:-$HOME/.cache}/unified-engineering-skills"

[[ -d "$SKILLS_DIR" ]] || { echo "Không có $SKILLS_DIR"; exit 1; }
[[ -d "$CACHE" ]] || { echo "Cache chưa tồn tại — chạy build.sh trước"; exit 1; }

find_upstream_dir() {
  local name="$1" upstream found
  for upstream in "$CACHE/mattpocock_skills" "$CACHE/anthropics_skills"; do
    [[ -d "$upstream" ]] || continue
    found="$(find "$upstream" -type f -path "*/$name/SKILL.md" -print -quit 2>/dev/null || true)"
    if [[ -n "$found" ]]; then dirname "$found"; return 0; fi
  done
  return 1
}

drift=0
while IFS= read -r -d '' skill_dir; do
  name="$(basename "$skill_dir")"
  [[ "$name" == "unified-setup" ]] && continue

  upstream_dir="$(find_upstream_dir "$name" || true)"
  if [[ -z "$upstream_dir" ]]; then
    echo "MISSING: upstream source for $name not found in cache"
    drift=$((drift + 1))
    continue
  fi

  if diff -qr "$upstream_dir" "$skill_dir" >/dev/null 2>&1; then
    echo "OK: $name (all files verbatim)"
    continue
  fi

  extension="$ROOT/overrides/$name/EXTENSIONS.md"
  if [[ -f "$extension" && -f "$upstream_dir/SKILL.md" && -f "$skill_dir/SKILL.md" ]]; then
    tmp="$(mktemp -d)"
    cp -R "$upstream_dir/." "$tmp/"
    {
      printf '\n\n> **Modification notice:** The following opt-in extension was added by Zinkerr Unified Engineering Skills. The upstream content above is retained.\n\n'
      cat "$extension"
    } >> "$tmp/SKILL.md"
    if diff -qr "$tmp" "$skill_dir" >/dev/null 2>&1; then
      echo "OK: $name (upstream tree intact; exact opt-in extension appended)"
      rm -rf "$tmp"
      continue
    fi
    rm -rf "$tmp"
  fi

  echo "DRIFT: $name (one or more files differ from upstream)"
  diff -qr "$upstream_dir" "$skill_dir" || true
  drift=$((drift + 1))
done < <(find "$SKILLS_DIR" -mindepth 2 -maxdepth 2 -type d -print0)

if ((drift == 0)); then
  echo "OK: all upstream skill trees are verbatim, except exact opt-in extensions"
fi
exit "$drift"
