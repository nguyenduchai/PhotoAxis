# BASIC-TOOLS-20261006 — bằng chứng local build 12

- `build-manifest.json`, `debug-test.log`, `test-summary.json`, `release-build.log`: provenance/full suite **248 PASS/1 FAIL Telex/6 SKIP**, Release cuối, source fingerprint, QA UUID/Core.
- `check-localization.log`, `generate-project.log`, `binary-verification.log`, `release-policy.log`: 678 khóa/547 tham chiếu, project inventory, codesign/architecture/minOS/UUID, 16 policy tests.
- `benchmark-summary.json`/`benchmark-provenance.json`: 6 benchmark Release PASS riêng; executable/UUID benchmark trước đổi thứ tự Levels, không phải UUID Release cuối. Các JSON interactions/open-export/stress/native-presentation/cache-texture/utilities giữ số đo thô; native probe FPS không được chứng nhận.
- `native-qa.json`, ba ảnh `native-*.png`: thao tác desktop riêng VI/EN với fixture tổng hợp; không là full acceptance.
- `native-tools.paxis`, `levels-before-paint.png`, `native-tools-print.png`, `native-output-audit.json`: project/asset/CRC/Levels/clipping/pixel/PPI được kiểm độc lập. Mọi dữ liệu là fixture tổng hợp, không tài liệu người dùng.
- `verify-native-pixels.swift`: chạy `xcrun swift verify-native-pixels.swift <thư mục chứa hai PNG>` để lặp kiểm pixels/metadata; không gọi renderer PhotoAxis. Bounding ROI dùng floor/ceil cho biên khử răng cưa.
- `distribution-manifest.json`, `SHA256SUMS.txt`, `packaging.log`, `delivery-receipt.json`: DMG local từ source sạch 83bf7fb, mount/tree/GPL/codesign/detach/copyhash; app/source cùng commit đã giao ngoài repo. Paths được chuẩn hóa `$REPO`, `$BUILD_ROOT`, `$HOME`; ID thiết bị đã bỏ khỏi summary.

Các file .xcresult và app/DMG/source archive giữ ngoài repo ở `$BUILD_ROOT`. Full test log thêm locator từ lệnh xcodebuild do Telex FAIL làm script set-e dừng trước echo; `TEST FAILED` và summary không bị đổi. [Báo cáo](../../CONG_CU_CO_BAN_2026-10-06.md).
