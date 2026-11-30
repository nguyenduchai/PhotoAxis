# Bằng chứng tester — build 21, 11/10/2026

[Báo cáo đầy đủ](../../KIEM_THU_TOAN_UNG_DUNG_2026-10-11.md). Source **`ae5f965`**, source fingerprint **`7789d97fe1089fa50bd3925676b9e462949487ec13b48478b03c20c1b729c7dd`**. Production Release UUID **`ACCA4E72-0C86-3AD0-B6FE-1CFFD3004DEB`**. 325 ca duy nhất **324 PASS / 1 FAIL / 0 SKIP**, 18 tooling PASS riêng; `releaseReady=false`.

## Đối chiếu tự động

- `test-case-inventory.json`: tất cả 325 target+identifier, kết quả/thời lượng Debug/Release và kết quả đã thực thi sau join; không cộng rerun.
- `inventory-summary.json`, `suite-summary.json`: tổng và 45 nhóm ca; Core67PASS, App257PASS/1FAIL sau Releasebenchmark.
- `debug-test.log`, `test-summary.json`: full cuối Debug318PASS/1FAIL/6SKIP, exit65. Sáu SKIP là benchmark cần Release.
- `release-benchmark.log`, `release-benchmark-summary.json`, `final-metrics/*.json`: sáu ca Release thật PASS; samples/worker/MTKView/stress/utility scope. `benchmark-summary.json` bỏ sample dài để đọc nhanh; số đo gốc giữ trong final-metrics.
- `baseline20-debug.log`, `baseline20-summary.json`, `baseline20-benchmark.log`, `baseline-metrics/*.json`: baseline cùng host trước sửa, riêng với binary cuối.
- `selection-before.log`: hai regression mới trước sửa, hai FAIL/8assertions. `selection-after.log`: hai PASS. Cả hai có trong final Debug, không cộng thêm vào tổng325.
- `native-ime.txt`, `ime-appkit-control.json`: synthetic Telex vẫn FAIL; AppKit control nguyên bản cũng ASCII. Không thay hardwareIME hoặc dùng paste để nghiệm thu.
- `release-tooling.log`: 18 policy/check-script/download/distribution cases PASS, nằm ngoài325ca ứng dụng.
- `release-build.log`, `generate-project.log`, `check-localization.log`, `binary-verification.log`, `build-manifest.json`: normal Release sau benchmark testability, project/plist/localization844keys617refs/signature/arm64minOS14/UUID/Core/fingerprint.
- `diagnostics-summary.json`:0constraintmessages, MetalMDB_MAP_FULL/log và một QoS runtimewarning vẫn giữ. Không suy số dòng thành số lỗi độc lập.

## Native và đầu ra

- `native-qa.json`:24mục có status/scope/bằng chứng, giới hạn thao tác con trỏ, target-machine/dataset/resize. Resize hai drag không đổi geometry nên CHƯA KIỂM CHỨNG.
- `before-escape-*.png` chỉ thuộc QA20 UUID `0CC24969-CF13-3D55-83BF-694DE164F3B1`; `native21-*` thuộc hai QA21 VI/EN có UUID/Core khớp Release21, re-signed bundle ID riêng. Không coi executable hashes của QA bằng production.
- `native-output-audit.json`: đọc độc lập PDF/ZIP/model/OCR/preset. VI–EN ZIP entries nguyên byte, immutable source giữ nguyên, project thử formatVersion1 (không có payload mới).
- `native21-privacy.paxis`, `native21-en.paxis`: fixture tự tạo, cover đen khóa; dự án vẫn giữ source, không phải file để chia sẻ bảo mật.
- `native21-sheet.pdf` hai trang, `native21-print.pdf` một trang: output native, mọi trang đã render bằng Poppler và kiểm trực quan; `sheet-page-1.png`, `sheet-page-2.png`, `print-page.png`. A4/font/caption/che đúng trong fixture này; không printer giấy thật.
- `native21-ocr.txt`, `native21-ocr-roi.txt`: whole bốn dòng, ROI ba dòng chính xác trên một fixture; không chứng nhận độ chính xác mọi tài liệu hoặc sửa OCRengine.
- `native21-settings.*.ax.txt`, theme/search PNG: bảy nhóm/settings/live theme/scoped search. `native21-quit-*`: Cancel giữ hai tab fixture.

## Chân dung Vision và cài local

- `portrait-fixture-provenance.json`: NASAfixture có provenance/usageguidelines, originalSHA xác minh lại; gốc/output portrait giữ ngoàiGit. Một fixture1041×1325, không dataset portrait/phông xanh thật đa dạng.
- `vision-pixel-audit.json`, `vision-imageio-audit.json`:579.713opaque nguyên byte,761.402transparent,38.210partial; matchingAppleImageIO→RGBA8sRGB audit độc lập maxdiff0PASS.
- `vision-independent-audit.json`: PillowJPEGdecoder so sánh ban đầu không bằng, giữ diagnostic; không kết luận mọi decoder JPEG có pixel giống nhau.
- `local-install-receipt.json`: bản21 đã cài Applications, tree/file/mode/symlink/executable/Core/signature bằng Release; backup20/19; empty main workspace/normalquit/processabsence/staging/rollback. `installed21-welcome.*`, `installed21-settings.*` xác minh khởi chạy/version21 và giữ VI/System/cm.
- `acceptance-qualification.json`: đủ43mục A01–A43 với quyết định lịch sử/phần thiếu;19PASSbuild3 không tự thành currentfullacceptance. `currentFullAcceptancePassedCount=null`, không ngụ ý0ca có bằng chứng.

## Tính toàn vẹn và giới hạn

`$REPO`, `$HOME`, `$BUILD_ROOT` thay đường dẫn cá nhân; device ID/temp paths được lọc. `$BUILD_ROOT` trên host là `~/Library/Developer/PhotoAxisBuilds/83990cd22abb`. Xcresult nguyên bản giữ ngoài Git, đúng tên trong báo cáo. `build-manifest.json` chụp hash file tầng trên tại lần collect cuối; `SHA256SUMS.txt` chụp đệ quy mọi artifact (trừ chính nó), bao gồm thư mục metrics và manifest. Không chỉnh artifact sau khi tính checksum mà không cập nhật lại checksum.

Không force quit/tài liệu cá nhân, không phát hành DMG21/push/remoteCI/Pages trong đợt này. Ad-hoc local không là DeveloperID/notarized/Gatekeeperclean; macOS14/non-Retina/M1-16GB/VoiceOver/IME thật/fullnative/physicalprinter/longrun/fullquota còn thiếu. Báo cáo hiện hành và các tài liệu tiến độ đã cập nhật; artifacts lịch sử giữ nguyên phạm vi riêng.
