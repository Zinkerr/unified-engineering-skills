#!/usr/bin/env bash
# Install dist/ into Claude Code or Codex.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TARGET=""
DIST="$ROOT/dist"

say() { printf '\033[1;36m→\033[0m %s\n' "$*"; }
ok()  { printf '\033[1;32m✓\033[0m %s\n' "$*"; }
warn(){ printf '\033[1;33m⚠\033[0m %s\n' "$*" >&2; }
fail(){ printf '\033[1;31m✗\033[0m %s\n' "$*" >&2; exit 1; }

while (($#)); do
  case "$1" in
    --target) (($# >= 2)) || fail "--target cần giá trị"; TARGET="$2"; shift 2 ;;
    --dist) (($# >= 2)) || fail "--dist cần thư mục"; DIST="$(cd "$2" && pwd)"; shift 2 ;;
    -h|--help) echo "Usage: ./install.sh --target claude-code|codex [--dist DIR]"; exit 0 ;;
    *) fail "Tham số không hợp lệ: $1" ;;
  esac
done

[[ -d "$DIST/skills" ]] || fail "Không có $DIST/skills — chạy ./build.sh trước"
[[ -n "$TARGET" ]] || fail "Cần --target claude-code hoặc --target codex"

case "$TARGET" in
  claude-code)
    echo "Trong Claude Code, thêm marketplace local:"
    echo "  /plugin marketplace add $DIST"
    echo "Sau đó cài plugin:"
    echo "  /plugin install unified-engineering-skills@unified-engineering-skills"
    echo "Kiểm tra: /unified-setup"
    ;;
  codex)
    AGENTS_DIR="${HOME}/.agents/skills"
    mkdir -p "$AGENTS_DIR"
    say "Tạo symlink skill vào $AGENTS_DIR"
    while IFS= read -r -d '' skill_md; do
      skill_dir="$(dirname "$skill_md")"
      name="$(basename "$skill_dir")"
      target="$AGENTS_DIR/$name"
      if [[ -e "$target" || -L "$target" ]]; then
        warn "$name đã tồn tại — bỏ qua"
      else
        ln -s "$skill_dir" "$target"
        ok "$name"
      fi
    done < <(find "$DIST/skills" -mindepth 3 -maxdepth 3 -name SKILL.md -print0)
    echo "Kiểm tra: gọi skill unified-setup trong Codex."
    ;;
  *) fail "Target không hỗ trợ: $TARGET" ;;
esac
