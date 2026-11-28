# Unified Engineering Skills — Agent Entry Point

## Nguyên tắc cốt lõi

1. **Không viết code khi chưa có spec hoặc ticket rõ ràng.** Feature mới + yêu cầu mơ hồ → đề nghị `/grill-with-docs`.
2. **Mỗi ticket implement trong một context window mới.**
3. **`/to-spec` không phỏng vấn lại.** Nó tổng hợp từ discovery.
4. **Document skills là công cụ xuất, không phải nguồn chân lý.**
5. **Một chiều phụ thuộc:** Matt skills gọi Anthropic skills. Anthropic skills không gọi ngược lại.

## Điều hướng

| Tình huống | Hành động |
|---|---|
| Feature mới, yêu cầu mơ hồ | `/grill-with-docs` |
| Đã có spec, cần chia việc | `/to-tickets` |
| Có ticket, cần implement | `/implement` |
| Bug khó, không tái hiện ngay | `/diagnosing-bugs` |
| Cần cải thiện kiến trúc | `/improve-codebase-architecture` |
| Cần xuất DOCX/PDF/PPTX/XLSX | `docx` / `pdf` / `pptx` / `xlsx` |
| Cần dựng MCP server | `mcp-builder` |

## Invocation policy

- **Model-invoked:** `tdd`, `diagnosing-bugs`, `domain-modeling`, `docx`, `pdf`, `pptx`, `xlsx`, `webapp-testing`
- **User-invoked:** `grill-with-docs`, `to-spec`, `to-tickets`, `implement`, `code-review`

## Cấu hình dự án

Đọc `.agents/config.md` nếu tồn tại. Chưa có → đề nghị `/unified-setup`.

**Quan trọng:** Anthropic skills (docx/pdf/pptx/xlsx/webapp-testing/mcp-builder) không đọc file config này. Chúng chỉ nhận snapshot tại seam.
