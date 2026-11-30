# Bằng chứng kiểm thử toàn ứng dụng — 07/10/2026

Bản cuối 1.0.0 (18). Full Debug: **295 = 288 PASS / 1 FAIL / 6 benchmark SKIP**; scheme benchmark Release chạy riêng **6 PASS / 0 FAIL / 0 SKIP**. Hợp theo identifier duy nhất: **294 PASS / 1 FAIL**, không cộng hai lần sáu benchmark. Release tooling 18 PASS.

- `build-manifest.json`, `tracked-source-provenance.json`: source commit/fingerprint, release UUID/binary/Core, target, toolchain; inputs tracked đối chiếu Git. QA bundle đổi namespace/re-sign, UUID/Core vẫn phải khớp compiled Release của đúng build.
- `test-summary.json`, `test-case-inventory.json`, `test-groups.json`: từng ca và nhóm; không dùng số unit tests làm số ca A01–A43 đã nghiệm thu.
- `debug-test.log`, `release-build.log`, `benchmark-test.log`, `release-policy.log`: log đã thay local paths/device IDs. `.xcresult` gốc nằm tại `$BUILD_ROOT/test-results`, không tải lên Git.
- `benchmark-summary.json`, `benchmark-provenance.json`, sáu JSON số đo: Release có testability cho đo, không phải binary shipping. Scope worker/synthetic/floating MTKView, không physical input/M1-16GB/macOS14.
- `native-qa.json`: phạm vi từng build 15 tái hiện, 16 regression, 17 workflow/VIEN và 18 cuối. AX/screenshot có prefix build tương ứng; không nhận bằng chứng GUI cũ là final binary.
- `native-output-audit.json`, `native-final-output-audit.json`, `audit-outputs.py`: Poppler/PDF objects/PNG outside-mask/project ZIP/SHA; artifacts native gốc ngoài repository. Script nhận `--input-root` nên không phụ thuộc nơi sao chép script.
- `ime-appkit-control.json`: PhotoAxis và NSTextView nguyên bản cùng không chuyển dấu với in-process synthetic NSEvent; original Telex test giữ FAIL. Không thay ca Telex/VNI/hardware bằng paste Unicode.
- `local-install-receipt.json`: cài an toàn, backup, Release/Applications tree/binary/Core/version/build/signature.

- `delivery-receipt.json`, `distribution-manifest.json`, `packaging.log`, `SHA256SUMS.txt`: clean source archive/203 inputs/GPL/DMG mount/tree/codesign/hash và bản giao Downloads. Cùng thuật toán distribution, DMG/Release/Applications có tree hash bằng nhau; install receipt dùng cách mã hóa symlink khác, không so trực tiếp hai mã hash khác thuật toán.

Tất cả ảnh/tài liệu là fixture synthetic hoặc ảnh NASA có provenance từ gói ID Photo; không dùng hồ sơ cá nhân. Native OCR whole exact; ROI phạm vi đạt nhưng sai một dấu, ghi PARTIAL. Máy in ngoại tuyến; không gửi job giấy. `releaseReady=false`, chưa đủ Developer ID/notary/Gatekeeper/máy đích/full native acceptance.

[Báo cáo đầy đủ](../../KIEM_THU_TOAN_UNG_DUNG_2026-10-07.md).
