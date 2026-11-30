# UNIFIED-WORKSPACE-20261006 — build 13

Bằng chứng phiên bắt đầu 06/10; chốt tài liệu 07/10/2026 theo ngày client. Nguồn/app đã đóng gói từ commit sạch40e1fbc; đây là cập nhật bố cục native, không chứng nhận public.

- `build-manifest.json`: code fingerprint, Release UUID/SHA, Core SHA, QA copies và checksum bằng chứng. Raw fingerprint của collector gồm generated fixtures/Finder metadata; `trackedSourceFingerprintSHA256` chỉ gồm 194 file source/config/tests/tooling theo Git để đối chiếu archive.
- `debug-test.log`/`test-summary.json`: 258 tổng,251 PASS/1 known Telex FAIL/6 opt-in SKIP, giữ exit65 trong log; không đổi FAIL thành PASS.
- `targeted-summary.json`: 24 PASS/0 FAIL/0 SKIP từ xcresult thật. Log /tmp targeted không còn sau chuyển phiên; không dựng log thay thế. Bundle gốc vẫn ở BUILD_ROOT/test-results.
- `release-build.log`/`binary-verification.log`/`release-tooling.log`: Release/codesign/arch/minOS,18policy PASS.
- `check-localization.log`/`generate-project.log`:675khóaVIEN/544refs và inventory PASS.
- Ba PNG native và AX snapshots: VI tối Properties/History; EN sáng Layers. Các bản sao QA dùng bundle ID riêng, UUID/Core khớp Release nhưng executable SHA khác do Info/signature.
- `native-qa.json`/`native-project-audit.json`: scope/tab/collapse/duplicate→Undo và nguyên byte .paxis/model/asset/CRC. Tất cả dùng dữ liệu mẫu.
- `distribution-manifest.json`/`packaging.log`/`SHA256SUMS.txt`/`delivery-receipt.json`: DMG local mount/tree/codesign/GPL/source/detach/hash, app/source tương ứng và Downloads copy.

Không có DMG/app/DerivedData/xcresult lớn trong Git; đường dẫn cá nhân đã đổi thành biến, device ID của summary đã bỏ. 19/43 vẫn thuộc build3. Không benchmark lại hoặc kiểm full VIEN utilities/máy đích/IME/public install. Không tự thay app trong Applications hoặc push/deploy.
