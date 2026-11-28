#!/usr/bin/env bash
# Build dist/ from upstream repositories + orchestrator.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROFILE="core"
OUTPUT="$ROOT/dist"
ALLOW_OVERRIDES=false
CACHE="${XDG_CACHE_HOME:-$HOME/.cache}/unified-engineering-skills"

say()  { printf '\033[1;36m→\033[0m %s\n' "$*"; }
ok()   { printf '\033[1;32m✓\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m⚠\033[0m %s\n' "$*" >&2; }
fail() { printf '\033[1;31m✗\033[0m %s\n' "$*" >&2; exit 1; }

while (($#)); do
  case "$1" in
    --profile) (($# >= 2)) || fail "--profile cần giá trị"; PROFILE="$2"; shift 2 ;;
    --output) (($# >= 2)) || fail "--output cần thư mục"; OUTPUT="$2"; [[ "$OUTPUT" = /* ]] || OUTPUT="$ROOT/$OUTPUT"; shift 2 ;;
    --allow-overrides) ALLOW_OVERRIDES=true; shift ;;
    -h|--help)
      cat <<'HELP'
Usage: ./build.sh [--profile core|core+docs|full] [--output DIR] [--allow-overrides]
HELP
      exit 0 ;;
    *) fail "Tham số không hợp lệ: $1" ;;
  esac
done

command -v git >/dev/null 2>&1 || fail "Cần git"
command -v awk >/dev/null 2>&1 || fail "Cần awk"
[[ -f "$ROOT/skills.lock" ]] || fail "Thiếu skills.lock"
[[ -f "$ROOT/profiles/$PROFILE.conf" ]] || fail "Không có profile: $PROFILE"

mkdir -p "$CACHE"
declare -A UPSTREAM_DIRS=()

while IFS=$'\t' read -r repo ref path_hint; do
  [[ -z "${repo:-}" || "$repo" == \#* ]] && continue
  name="${repo//\//_}"
  dest="$CACHE/$name"
  url="https://github.com/${repo}.git"

  if [[ ! -d "$dest/.git" ]]; then
    say "Clone $repo"
    git clone "$url" "$dest" >/dev/null
  fi

  if [[ "$ref" == "HEAD" ]]; then
    warn "$repo dùng HEAD — build không reproducible"
    git -C "$dest" fetch origin --prune >/dev/null
    git -C "$dest" checkout --quiet origin/HEAD 2>/dev/null || git -C "$dest" checkout --quiet "$(git -C "$dest" symbolic-ref refs/remotes/origin/HEAD | sed 's#^refs/remotes/origin/##')"
  else
    git -C "$dest" fetch origin "$ref" >/dev/null 2>&1 || fail "Không fetch được ref '$ref' từ $repo"
    git -C "$dest" checkout --quiet FETCH_HEAD
  fi
  UPSTREAM_DIRS["${repo%%/*}"]="$dest"
  ok "$repo @ $(git -C "$dest" rev-parse --short HEAD)"
done < "$ROOT/skills.lock"

find_skill() {
  local upstream="$1" name="$2" candidate
  for candidate in \
    "$upstream/$name" \
    "$upstream/skills/$name" \
    "$upstream/document-skills/$name" \
    "$upstream/skills/$name/SKILL.md"; do
    if [[ -d "$candidate" ]]; then printf '%s\n' "$candidate"; return 0; fi
    if [[ -f "$candidate" && "$candidate" == */SKILL.md ]]; then dirname "$candidate"; return 0; fi
  done
  # Fallback: locate a directory containing the exact skill's SKILL.md.
  candidate="$(find "$upstream" -type f -path "*/$name/SKILL.md" -print -quit 2>/dev/null || true)"
  [[ -n "$candidate" ]] && dirname "$candidate" && return 0
  return 1
}

say "Build dist → $OUTPUT (profile=$PROFILE)"
rm -rf "$OUTPUT"
mkdir -p "$OUTPUT/skills"

cp -R "$ROOT/orchestrator/skills/00-config" "$OUTPUT/skills/"
ok "unified-setup"

while IFS=: read -r source name category; do
  [[ -z "${source:-}" || "$source" == \#* ]] && continue
  case "$source" in
    matt) upstream="$CACHE/mattpocock_skills" ;;
    ant) upstream="$CACHE/anthropics_skills" ;;
    *) warn "Unknown source: $source"; continue ;;
  esac

  src="$(find_skill "$upstream" "$name")" || { warn "$name không tìm thấy trong $upstream — bỏ qua"; continue; }
  [[ -f "$src/SKILL.md" ]] || { warn "$name không có SKILL.md — bỏ qua"; continue; }

  dest="$OUTPUT/skills/$category/$name"
  mkdir -p "$(dirname "$dest")"
  cp -R "$src" "$dest"

  if $ALLOW_OVERRIDES && [[ -f "$ROOT/overrides/$name/EXTENSIONS.md" ]]; then
    printf '\n\n<!-- === EXTENSIONS (opt-in) === -->\n\n' >> "$dest/SKILL.md"
    cat "$ROOT/overrides/$name/EXTENSIONS.md" >> "$dest/SKILL.md"
    warn "$name (đã áp dụng override)"
  else
    ok "$name"
  fi
done < "$ROOT/profiles/$PROFILE.conf"

cp "$ROOT/orchestrator/AGENTS.md" "$OUTPUT/AGENTS.md"
cp -R "$ROOT/orchestrator/.claude-plugin" "$OUTPUT/"
mkdir -p "$OUTPUT/workflows"
cp "$ROOT"/orchestrator/workflows/*.md "$OUTPUT/workflows/"
cp "$ROOT/LICENSE" "$OUTPUT/LICENSE"
mkdir -p "$OUTPUT/THIRD_PARTY_NOTICES"

cp "$CACHE/mattpocock_skills/LICENSE" \
   "$OUTPUT/THIRD_PARTY_NOTICES/Matt-Pocock-MIT-LICENSE.txt"

total="$(find "$OUTPUT/skills" -name SKILL.md -type f | wc -l | tr -d ' ')"
echo
ok "Build xong: $total skills trong $OUTPUT/"
echo "Tiếp theo:"
echo "  $ROOT/scripts/verify-one-direction.sh"
echo "  $ROOT/scripts/measure-context.sh"
echo "  $ROOT/scripts/check-drift.sh"
