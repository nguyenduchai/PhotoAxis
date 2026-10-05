# Bằng chứng tối ưu hiệu năng — 05/10/2026, build11

Đây là hồ sơ **triển khai và kiểm thử local**, không phải xác nhận public stable. Đọc [báo cáo](../../HIEU_NANG_2026-10-05.md) để phân biệt worker, presentation native và nghiệm thu máy đích. Toàn bộ fixture trong chặng này là ảnh synthetic/tiếng Việt thử nghiệm; không chứa ảnh hoặc hồ sơ cá nhân.

## Mã nguồn và binary

- Bản trước: `7d56a92abb188dbb50f5c739cbc32a1eb378abc7`.
- Tối ưu ban đầu: `7b4b376b9737e00e667e974039883c7f57379e56`, tạo context riêng cho các worker; phát hiện pool GPU cao trong phép đo tách process.
- Bản cuối: `6807268`, dùng chung CIContext/device immutable, vẫn giữ actor/command queue/cache riêng. `build-manifest.json` ghi full source commit/fingerprint/UUID/hash của sản phẩm cuối.
- Benchmark Release bật `ENABLE_TESTABILITY=YES`; sản phẩm Release tắt testability. UUID của lượt thử source7b4 được lưu trong experiment. UUID benchmark cuối chưa chụp trước khi dựng lại production; provenance ghi rõ giới hạn này cùng source/config/fixture/test logs. Không nhận benchmark executable là app giao.
- Bản QA đổi bundle ID/tên để tách khỏi app người dùng, ký ad-hoc lại. UUID/Core phải khớp Release; executable hash có thể khác do chữ ký. App giao dùng đúng production binary và Core, có source GPL tương ứng: `delivery-receipt.json`.
- Source archive là Git archive của source cuối. Tám tệp `Fixtures/Generated/` không được theo dõi trong Git; archive có generator Swift và các fixture cố định `Fixtures/P02/`. Fingerprint của lần đo vẫn tính bộ Generated đã dùng tại máy này; không nhận archive tự chứa tám tệp đó hoặc sinh byte giống nhau trên mọi SDK.

`$BUILD_ROOT` là `~/Library/Developer/PhotoAxisBuilds/83990cd22abb`, `$REPO` là checkout PhotoAxis. Logs thay đường dẫn nhà/thiết bị/tạm bằng biến; `.xcresult`, app và project/PNG full-size ở build root ngoài Git. `sourceFingerprintSHA256` tính theo danh sách `sourceFiles` và thuật toán trong manifest; tài liệu/evidence không tham gia fingerprint mã biên dịch. `evidenceSHA256` cuối là danh sách hash đệ quy tương đối của mọi tệp bằng chứng, ngoại trừ chính manifest để tránh tự tham chiếu.

## Bảng tra hồ sơ

| Tệp/thư mục | Chứng minh và giới hạn |
| --- | --- |
| `build-manifest.json`, `binary-verification.log`, `release-build.log` | Source/config/fixtures fingerprint, Release UUID/hash/Core/arm64/minOS14/codesign; ad-hoc, chưa notarized. |
| `test-summary.json`, `debug-test.log` | Full suite cuối; giữ nguyên Telex FAIL, SKIP opt-in; runtime warnings thật. |
| `before/` | Ba benchmark trước tối ưu trên cùng host/fixture. |
| `after/`, `comparison.json` | Sáu benchmark cuối, worker p95 trước/sau. Interactions là bitmap worker; không tính physical input/UI/presentation. Chuỗi scope “desktop is locked” trong raw test là mô tả template cũ, không bằng chứng Mac khóa trong đợt này. |
| `isolated-memory/` | Mỗi process mới chạy một test lifecycle đủ quota, tuần tự: baseline/context riêng/context chung. 5 vòng, decoded cache sau đóng0; Metal snapshot không phải GPU peak và không chứng nhận không leak dài hạn. |
| `experiment/separate-context/` | Logs/manifest/benchmarks/trace của source7b4 trước sửa pool; giữ lịch sử, không nhận là kết quả sản phẩm cuối. |
| `experiment/native-presentation-bitmap.json` | Lượt thử bitmap146frame, khác lựa chọn GPU cuối; không là mouse thật hoặc máy chuẩn. |
| `native-qa.json`, `native-release-trace.json` | Native Release VI và phạm vi mẫu timestamp input/request/drawable-present; không quy thành FPS liên tục hoặc full A01–A43. |
| `native-output-audit.json`, `native-final-output-audit.json` | File qua hộp thoại native: `.paxis` SHA/CRC/nguồn/paint/cover; PNG opaque-cover; PDF raster-only; caption/ROI/TXT. Phân biệt reference Apple/Pillow decoder. |
| `independent-decode-reference.swift` | Reference Image I/O + Core Image riêng, không gọi renderer PhotoAxis; nhận build root làm tham số, dùng JPEG benchmark ngoài Git. |
| `native-sheet-context-final.png`, `.pdf`, `native-ocr-context-final.txt` (kèm lượt ban đầu) | Mẫu đầu ra native nhỏ được giữ trong Git; project và PNG full có hash/size trong audit. |
| `runtime-warning-summary.json` | MDB_MAP_FULL/QoS còn mở; không dùng số dòng giảm để nhận sửa nguyên nhân. |
| `release-tooling.log` | 16 kiểm thử chính sách đóng gói/phát hành; không thay notarization/Gatekeeper. |
| `final-validation.json` | Đối chiếu source/archive/binary/UUID/GPL, đường dẫn báo cáo, test counts và audit lại PNG/PDF/TXT cuối; hash đệ quy được ghi riêng trong manifest. |

## Tái kiểm chứng

Dùng scripts đã kiểm vào Git: `scripts/check.sh`, `scripts/benchmark.sh`, `scripts/build.sh Release`. Script benchmark đòi đủ6PASS/0FAIL/0SKIP. Script check trả lỗi đúng khi Telex FAIL; hồ sơ giữ trạng thái này, không sửa exit code thành PASS. Chạy native riêng bằng bản sao QA, không thay app/tài liệu người dùng.

Phép đo memory riêng chỉ chọn `PhotoAxisAppTests/BenchmarkTests/testFullQuotaFiveTabsRepeatedLifecycleAndRecovery`, Release/testabilityYES, một process cho mỗi source. Source baseline được xuất bằng Git archive vào build root; không reset checkout đang làm. Kết quả tương ứng là ba `*-stress.json` và `*-test-summary.json`; không cộng các lần chạy lặp vào tổng test của full suite.

Máy M1 Pro/32GB/macOS27.0.1/Retina2× và tải desktop được ghi trong provenance. Chưa thay thế M1/16GB/macOS14/non-Retina, cold/warm Vision, maximum Scan/Sheet/Privacy/Paint hoặc bộ cài sạch. Project vẫn giữ nội dung dưới nét/lớp che; chỉ chia sẻ ảnh/PDF gộp đã rà soát.
