# Unified Engineering Skills

Unified Engineering Skills là dự án tích hợp độc lập. Repository này **không lưu nội dung skill gốc** của Matt Pocock hoặc Anthropic. Nó lưu:

- **Lockfile** ghi ref upstream cần dùng khi build.
- **Build script** tải upstream theo ref đã khóa, kiểm tra giấy phép và copy skill được chọn vào `dist/`.
- **Orchestrator** — phần điều phối, profile, workflow và công cụ build/install của dự án.

Kết quả build nằm ở `dist/` và bị gitignore. Nội dung upstream không nằm trong Git của repository này.

## Quick start

```bash
git clone https://github.com/Zinkerr/unified-engineering-skills.git
cd unified-engineering-skills
./build.sh --profile core+docs
./scripts/verify-one-direction.sh
./scripts/verify-licenses.sh
./scripts/measure-context.sh
./scripts/check-drift.sh
./install.sh --target claude-code   # hoặc --target codex
```

Yêu cầu: Git, Bash và kết nối Internet để tải upstream.

## Kiến trúc: một chiều, không hai chiều

Matt = orchestration spine. Anthropic = capability leaves. Mũi tên chỉ đi một chiều:

```text
grill-with-docs ──→ docx (khi cần xuất spec)
implement       ──→ webapp-testing (khi chạm UI)
code-review     ──→ pdf (khi cần report)
```

Anthropic skills không được gọi ngược Matt skills và không được đọc `.agents/config.md`. Kiểm tra tĩnh bằng `scripts/verify-one-direction.sh`; đây là kiểm tra theo các mẫu gọi đã biết, không phải chứng minh tuyệt đối.

## Profiles

| Profile | Metadata ước tính | Gồm |
|---|---:|---|
| `core` | ~1.500 token | Matt workflow + tdd + code-review + diagnosing-bugs |
| `core+docs` | ~2.200 token | core + docx + pdf + pptx + xlsx |
| `full` | ~3.000 token | core+docs + webapp-testing + mcp-builder + improve-codebase-architecture |

Mặc định `core`. Nâng cấp chủ động. `scripts/measure-context.sh` dùng ước lượng ký tự/4, không phải tokenizer chính xác.

## Upstream refs và reproducibility

`skills.lock` không dùng `HEAD`:

| Upstream | Ref | Lý do |
|---|---|---|
| `mattpocock/skills` | `d1478fcb140db0b93c0c8df17bcfd311844749d0` | Commit của bản phát hành MIT v1.3.2; pin bằng SHA bất biến. |
| `anthropics/skills` | `2c5958ecac7cee2b583967a2c4981d0f4a75c579` | Commit cố định có giấy phép Apache 2.0 cho các skill Anthropic được chọn. |

**Mức độ tái lập:** Cả hai upstream đều được khóa bằng SHA commit 40 ký tự. Để cập nhật, hãy rà soát nội dung và giấy phép của từng skill rồi thay SHA có chủ đích; không dùng `HEAD` hoặc tag có thể bị di chuyển.

Không cập nhật ref Anthropic một cách tự động. Các phiên bản upstream mới có thể thay đổi điều khoản giấy phép; build script sẽ từ chối skill Anthropic nếu `LICENSE.txt` không còn xác nhận Apache License 2.0.

## License gate khi build

Build script kiểm tra:

- Repository Matt phải có file `LICENSE` nhận diện được là MIT.
- Mỗi Anthropic skill được chọn phải có `LICENSE.txt` ghi rõ Apache License Version 2.0.
- Nếu thiếu file giấy phép hoặc giấy phép không khớp, build dừng thay vì phân phối nội dung chưa được xác minh.
- Giấy phép Anthropic `LICENSE.txt` được giữ nguyên trong từng thư mục skill ở `dist/`.
- Giấy phép MIT gốc của Matt được copy vào `dist/THIRD_PARTY_NOTICES/`.

Chi tiết attribution và ranh giới giấy phép: `THIRD_PARTY_NOTICES.md`.

## Overrides

Mặc định tắt. Nếu cần thêm hướng dẫn mà không chỉnh trực tiếp phần upstream:

```bash
mkdir -p overrides/tdd
cat > overrides/tdd/EXTENSIONS.md <<'EXT'
Sau khi tdd pass, chạy thêm lint.
EXT

./build.sh --profile core --allow-overrides
```

Build sẽ nối extension sau nội dung gốc và thêm thông báo phần mở rộng do dự án này thêm vào. `scripts/check-drift.sh` so sánh toàn bộ thư mục skill; chỉ chấp nhận sai khác `SKILL.md` nếu nó khớp chính xác extension opt-in.

## Cài đặt

```bash
./install.sh --target claude-code
# hoặc
./install.sh --target codex
```

## Independence and attribution

Đây là dự án tích hợp độc lập, không được Matt Pocock hoặc Anthropic bảo trợ hay xác nhận. Tên của họ chỉ được sử dụng để nhận diện nguồn upstream. Quyền tác giả của nội dung upstream vẫn thuộc các chủ sở hữu tương ứng.

## License

- Các thành phần gốc do dự án này sở hữu: MIT, xem `LICENSE`.
- Matt Pocock skills: MIT theo upstream, giữ thông báo gốc.
- Anthropic skills: Apache 2.0 tại commit được khóa trong `skills.lock`; giữ `LICENSE.txt` gốc của từng skill.
- Các giấy phép bên thứ ba không bị thay thế bởi MIT của repository này.

Xem `THIRD_PARTY_NOTICES.md` trước khi phân phối lại `dist/`.
