#!/usr/bin/env bash
# Build dist/ from upstream repositories + project-owned orchestrator.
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

The build rejects HEAD refs and validates upstream licenses before copying skills.
HELP
      exit 0 ;;
    *) fail "Tham số không hợp lệ: $1" ;;
  esac
done

command -v git >/dev/null 2>&1 || fail "Cần git"
command -v awk >/dev/null 2>&1 || fail "Cần awk"
command -v grep >/dev/null 2>&1 || fail "Cần grep"
[[ -f "$ROOT/skills.lock" ]] || fail "Thiếu skills.lock"
[[ -f "$ROOT/profiles/$PROFILE.conf" ]] || fail "Không có profile: $PROFILE"

# Canonicalize the output path and prevent rm -rf from targeting the repo or its sources.
mkdir -p "$(dirname "$OUTPUT")"
OUTPUT="$(cd "$(dirname "$OUTPUT")" && pwd)/$(basename "$OUTPUT")"
ROOT_CANON="$(cd "$ROOT" && pwd)"
[[ "$OUTPUT" != "/" && "$OUTPUT" != "$ROOT_CANON" ]] || fail "Output path nguy hiểm: $OUTPUT"
case "$ROOT_CANON/" in
  "$OUTPUT/"*) fail "Output không được là thư mục cha của repository: $OUTPUT" ;;
esac
case "$OUTPUT" in
  "$ROOT_CANON"/*)
    [[ "$OUTPUT" == "$ROOT_CANON/dist" ]] || fail "Output nằm trong source tree; chỉ cho phép $ROOT_CANON/dist"
    ;;
esac

mkdir -p "$CACHE"

# Fetch and checkout every explicitly locked upstream. HEAD is deliberately rejected.
while IFS=$'\t' read -r repo ref path_hint; do
  [[ -z "${repo:-}" || "$repo" == \#* ]] && continue
  [[ -n "${ref:-}" ]] || fail "Thiếu ref trong skills.lock cho $repo"
  [[ "$ref" != "HEAD" ]] || fail "$repo vẫn dùng HEAD. Hãy pin SHA hoặc release tag trong skills.lock."

  name="${repo//\//_}"
  dest="$CACHE/$name"
  url="https://github.com/${repo}.git"

  if [[ ! -d "$dest/.git" ]]; then
    say "Clone $repo"
    git clone "$url" "$dest" >/dev/null
  fi

  say "Fetch $repo @ $ref"
  if [[ "$ref" =~ ^[0-9a-fA-F]{40}$ ]]; then
    # GitHub may reject a fetch request that asks for an arbitrary SHA directly.
    # First use an object already present in the clone; if the cache is shallow,
    # fetch its history so an older commit reachable from an upstream branch exists locally.
    if ! git -C "$dest" cat-file -e "${ref}^{commit}" 2>/dev/null; then
      shallow="$(git -C "$dest" rev-parse --is-shallow-repository)"
      if [[ "$shallow" == "true" ]]; then
        say "  Cache là shallow clone; tải lịch sử upstream để tìm SHA đã pin"
        git -C "$dest" fetch --unshallow origin >/dev/null 2>&1 || \
          fail "Không thể tải đầy đủ lịch sử $repo để tìm SHA $ref"
      else
        git -C "$dest" fetch --all --tags origin >/dev/null 2>&1 || \
          fail "Không thể cập nhật refs của $repo để tìm SHA $ref"
      fi
    fi
    git -C "$dest" cat-file -e "${ref}^{commit}" 2>/dev/null || \
      fail "SHA $ref không tồn tại trong lịch sử đã tải của $repo"
    git -C "$dest" checkout --quiet --detach "$ref"
  else
    git -C "$dest" fetch --depth 1 origin "$ref" >/dev/null 2>&1 || \
      fail "Không fetch được tag/ref '$ref' từ $repo"
    git -C "$dest" checkout --quiet --detach FETCH_HEAD
  fi

  resolved="$(git -C "$dest" rev-parse HEAD)"
  if [[ "$ref" =~ ^[0-9a-fA-F]{40}$ && "$resolved" != "$ref" ]]; then
    fail "SHA thực tế của $repo không khớp skills.lock (expected $ref, got $resolved)"
  fi
  if [[ ! "$ref" =~ ^[0-9a-fA-F]{40}$ ]]; then
    warn "$repo dùng tag '$ref', không phải SHA bất biến; SHA thực tế sẽ được ghi vào dist manifest."
  fi
  ok "$repo @ $resolved"
done < "$ROOT/skills.lock"

find_skill() {
  local upstream="$1" name="$2" candidate
  for candidate in \
    "$upstream/$name" \
    "$upstream/skills/$name" \
    "$upstream/document-skills/$name"; do
    if [[ -d "$candidate" && -f "$candidate/SKILL.md" ]]; then
      printf '%s\n' "$candidate"
      return 0
    fi
  done
  candidate="$(find "$upstream" -type f -path "*/$name/SKILL.md" -print -quit 2>/dev/null || true)"
  [[ -n "$candidate" ]] && dirname "$candidate" && return 0
  return 1
}

say "Build dist → $OUTPUT (profile=$PROFILE)"
rm -rf "$OUTPUT"
mkdir -p "$OUTPUT/skills" "$OUTPUT/THIRD_PARTY_NOTICES"

# Orchestrator-owned skill.
cp -R "$ROOT/orchestrator/skills/00-config" "$OUTPUT/skills/"
ok "unified-setup"

NEEDS_MATT=false
NEEDS_ANT=false

while IFS=: read -r source name category; do
  [[ -z "${source:-}" || "$source" == \#* ]] && continue

  case "$source" in
    matt)
      upstream="$CACHE/mattpocock_skills"
      NEEDS_MATT=true
      ;;
    ant)
      upstream="$CACHE/anthropics_skills"
      NEEDS_ANT=true
      ;;
    *) fail "Unknown source '$source' in profile $PROFILE" ;;
  esac

  [[ -d "$upstream" ]] || fail "Không có cache upstream: $upstream"
  src="$(find_skill "$upstream" "$name")" || fail "Skill '$name' không tìm thấy trong $upstream"

  if [[ "$source" == "ant" ]]; then
    license_file="$src/LICENSE.txt"
    [[ -f "$license_file" ]] || fail "Anthropic skill '$name' thiếu LICENSE.txt; từ chối phân phối."
    grep -Fq "Apache License" "$license_file" && grep -Fq "Version 2.0" "$license_file" || \
      fail "Anthropic skill '$name' không khai báo Apache License 2.0 tại ref đã khóa; từ chối phân phối."
  fi

  dest="$OUTPUT/skills/$category/$name"
  mkdir -p "$(dirname "$dest")"
  cp -R "$src" "$dest"

  if $ALLOW_OVERRIDES && [[ -f "$ROOT/overrides/$name/EXTENSIONS.md" ]]; then
    {
      printf '\n\n> **Modification notice:** The following opt-in extension was added by Zinkerr Unified Engineering Skills. The upstream content above is retained.\n\n'
      cat "$ROOT/overrides/$name/EXTENSIONS.md"
    } >> "$dest/SKILL.md"
    warn "$name (đã thêm extension; file có thông báo sửa đổi)"
  else
    ok "$name"
  fi
done < "$ROOT/profiles/$PROFILE.conf"

# Preserve the upstream MIT license when any Matt skills are included.
if $NEEDS_MATT; then
  matt_license="$CACHE/mattpocock_skills/LICENSE"
  [[ -f "$matt_license" ]] || fail "Matt upstream thiếu LICENSE"
  grep -Eiq 'MIT License|Permission is hereby granted, free of charge' "$matt_license" || \
    fail "Không xác minh được MIT license của Matt; từ chối phân phối."
  cp "$matt_license" "$OUTPUT/THIRD_PARTY_NOTICES/Matt-Pocock-MIT-LICENSE.txt"
fi

# Preserve upstream per-skill LICENSE.txt files (copied with each skill) and emit provenance.
if $NEEDS_ANT; then
  : > "$OUTPUT/THIRD_PARTY_NOTICES/Anthropic-skills.txt"
  printf 'Anthropic skills are copied with their original per-skill LICENSE.txt files.\n' \
    > "$OUTPUT/THIRD_PARTY_NOTICES/Anthropic-skills.txt"
fi

cp "$ROOT/LICENSE" "$OUTPUT/LICENSE"
cp "$ROOT/THIRD_PARTY_NOTICES.md" "$OUTPUT/THIRD_PARTY_NOTICES/README.md"
cp "$ROOT/skills.lock" "$OUTPUT/THIRD_PARTY_NOTICES/skills.lock"

{
  echo "Unified Engineering Skills build manifest"
  echo "Profile: $PROFILE"
  echo "Built from skills.lock refs; resolved commit IDs follow."
  echo
  while IFS=$'\t' read -r repo ref path_hint; do
    [[ -z "${repo:-}" || "$repo" == \#* ]] && continue
    name="${repo//\//_}"
    resolved="$(git -C "$CACHE/$name" rev-parse HEAD)"
    printf '%s\tref=%s\tcommit=%s\n' "$repo" "$ref" "$resolved"
  done < "$ROOT/skills.lock"
} > "$OUTPUT/THIRD_PARTY_NOTICES/UPSTREAMS.lock"

cp "$ROOT/orchestrator/AGENTS.md" "$OUTPUT/AGENTS.md"
cp -R "$ROOT/orchestrator/.claude-plugin" "$OUTPUT/"
mkdir -p "$OUTPUT/workflows"
cp "$ROOT"/orchestrator/workflows/*.md "$OUTPUT/workflows/"

total="$(find "$OUTPUT/skills" -name SKILL.md -type f | wc -l | tr -d ' ')"
echo
ok "Build xong: $total skills trong $OUTPUT/"
echo "License gate: PASS"
echo "Upstream revisions: $OUTPUT/THIRD_PARTY_NOTICES/UPSTREAMS.lock"
echo "Tiếp theo:"
echo "  $ROOT/scripts/verify-one-direction.sh"
echo "  $ROOT/scripts/verify-licenses.sh"
echo "  $ROOT/scripts/measure-context.sh"
echo "  $ROOT/scripts/check-drift.sh"
