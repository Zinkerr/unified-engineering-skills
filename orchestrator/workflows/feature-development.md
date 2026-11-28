# Feature Development

Điều kiện: đã chạy `/unified-setup`.

1. **Discovery** — `/grill-with-docs`
   - `domain-modeling` cập nhật `GLOSSARY.md` và ADR khi phù hợp.

2. **Specification** — `/to-spec`
   - Publish lên issue tracker theo `.agents/config.md`.
   - Nếu `document_output.enabled`, có thể gọi `docx`/`pdf` để xuất bản trình bày.
   - Snapshot spec được truyền cho document skill; document skill không tự đọc issue tracker.

3. **Task decomposition** — `/to-tickets`
   - Tạo tracer-bullet tickets và blocking edges.

4. **Implementation** — `/implement` (mỗi ticket một context mới)
   - Gọi `tdd` theo hướng test-first.
   - Chạm UI → gọi `webapp-testing` với kịch bản cụ thể, không chỉ yêu cầu chung chung “hãy test”.

5. **Review** — `code-review` (theo workflow implement)
   - Kiểm tra Standards và Spec conformance.
   - Nếu cần báo cáo PDF, gọi `pdf` với report đã được chốt nội dung.
