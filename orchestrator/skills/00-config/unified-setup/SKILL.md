---
name: unified-setup
description: Cấu hình Unified Engineering Skills cho repo hiện tại. Dùng khi chạy lần đầu hoặc muốn đổi issue tracker, domain docs hoặc document output.
disable-model-invocation: true
---

# Unified Setup

Hỏi người dùng **tuần tự**, từng mục một.

## 1. Issue tracker

- GitHub Issues → `type: github`, `repo: owner/repo`
- Linear → `type: linear`, `team_key: XXX`
- Jira → `type: jira`, `project_key: XXX`
- Local files → `type: local`, `directory: issues/`

## 2. Domain docs

Mặc định: `GLOSSARY.md` ở root, ADR trong `docs/adr/`.

## 3. Document output

Có cần xuất DOCX/PDF/PPTX/XLSX không? Nếu có, hỏi thư mục (mặc định `exports/`).

## 4. Ngôn ngữ

Spec và ticket viết bằng ngôn ngữ nào? Mặc định: giữ nguyên ngôn ngữ discovery.

## Đầu ra

Tạo `.agents/config.md` với cấu trúc YAML tương tự:

```yaml
issue_tracker:
  type: github
  repo: owner/repo
domain_docs:
  adr_dir: docs/adr
  glossary: GLOSSARY.md
document_output:
  enabled: true
  directory: exports/
language: vi
```

Nếu file đã tồn tại, hỏi trước khi ghi đè. Không tự bịa thông tin kết nối hoặc credential.

## Sau khi hoàn tất

Thông báo: “Đã ghi `.agents/config.md`. Bắt đầu bằng `/grill-with-docs` hoặc `/diagnosing-bugs`.”
