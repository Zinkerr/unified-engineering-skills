# Unified Engineering Skills

Repo này **không chứa** skill của Matt Pocock hay Anthropic. Nó chứa:

- **Lockfile** pin đúng commit của hai upstream.
- **Build script** clone upstream tại commit đã pin, copy verbatim.
- **Orchestrator** — lớp keo duy nhất do repo này sở hữu.

Kết quả build nằm ở `dist/` và bị gitignore. Nội dung upstream không nằm trong Git của repo này.

## Quick start

```bash
git clone <repo-url> && cd unified-engineering-skills
./build.sh --profile core+docs
./scripts/verify-one-direction.sh
./scripts/measure-context.sh
./scripts/check-drift.sh
./install.sh --target claude-code   # hoặc --target codex
```

## Kiến trúc: một chiều, không hai chiều

Matt = orchestration spine. Anthropic = capability leaves. Mũi tên chỉ đi một chiều:

```text
grill-with-docs ──→ docx (khi cần xuất spec)
implement       ──→ webapp-testing (khi chạm UI)
code-review     ──→ pdf (khi cần report)
```

Anthropic skills không được gọi ngược Matt skills và không được đọc `.agents/config.md`. Kiểm tra cơ bản bằng `scripts/verify-one-direction.sh`.

## Profiles

| Profile | Metadata ước tính | Gồm |
|---|---:|---|
| `core` | ~1.500 token | Matt workflow + tdd + code-review + diagnosing-bugs |
| `core+docs` | ~2.200 token | core + docx + pdf + pptx + xlsx |
| `full` | ~3.000 token | core+docs + webapp-testing + mcp-builder + improve-codebase-architecture |

Mặc định `core`. Nâng cấp chủ động. `scripts/measure-context.sh` kiểm tra budget metadata; phép tính hiện tại là ước lượng ký tự/4, không phải tokenizer chính xác.

## Pin upstream

`skills.lock` mặc định dùng `HEAD`. Để reproducible build, thay `HEAD` bằng commit SHA 40 ký tự:

```bash
git ls-remote https://github.com/mattpocock/skills.git HEAD
git ls-remote https://github.com/anthropics/skills.git HEAD
```

Sửa `skills.lock`, commit SHA vào repo. Lưu ý: build với `HEAD` không reproducible; build script sẽ cảnh báo.

## Overrides

Mặc định tắt. Nếu cần thêm hướng dẫn mà không chỉnh nội dung upstream:

```bash
mkdir -p overrides/tdd
cat > overrides/tdd/EXTENSIONS.md <<'EOF'
Sau khi tdd pass, chạy thêm lint.
EOF

./build.sh --profile core --allow-overrides
```

Override được nối vào cuối `SKILL.md` trong `dist/`. `check-drift.sh` sẽ báo khác biệt. Nội dung gốc trong cache vẫn nguyên vẹn.

## License

- Orchestrator và scripts: MIT.
- Matt Pocock skills: license theo upstream (MIT theo thông tin dự án).
- Anthropic skills: license theo từng skill/upstream; kiểm tra file LICENSE/NOTICE của commit được pin trước khi phân phối.

## Independence and Attribution

This is an independent integration project.

Matt Pocock and Anthropic retain ownership of their
respective original skills and materials.

This project does not claim authorship of third-party
skill content and does not imply endorsement by either party.

Third-party components remain subject to their original
licenses and copyright notices.
