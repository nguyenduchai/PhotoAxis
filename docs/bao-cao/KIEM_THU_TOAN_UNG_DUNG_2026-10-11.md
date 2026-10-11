# Kiểm thử toàn ứng dụng và debug — PhotoAxis 1.0.0 (21)

Ngày thực hiện: **11/10/2026**, Asia/Ho_Chi_Minh. Yêu cầu: đóng vai tester, chạy toàn bộ ca hiện có, debug, kiểm tra đầu ra và báo cáo. Nhánh local `codex/full-app-qa`; source sửa lỗi **`ae5f965d1cc90b8012793952f7671dcddb1f355d`**. Baseline `314d110`, build 20.

**Hoàn tất đợt kiểm thử thực tế và cài Release 21 vào `/Applications/PhotoAxis.app`.** 325 ca tự động duy nhất: **324 PASS / 1 FAIL / 0 SKIP** sau khi chạy sáu benchmark Release riêng. Đã sửa hai lỗi vùng chọn; cả hai ca hồi quy mới PASS. FAIL còn lại là Telex synthetic đã biết, vẫn được giữ trong kết quả. **Không kết luận toàn ứng dụng hết bug hoặc đủ điều kiện public**; `releaseReady=false`.

[Toàn bộ bằng chứng](bang-chung/TESTER-20261011/README.md) · [Inventory 325 ca](bang-chung/TESTER-20261011/test-case-inventory.json) · [Tổng hợp](bang-chung/TESTER-20261011/inventory-summary.json) · [Native scope](bang-chung/TESTER-20261011/native-qa.json) · [Receipt cài](bang-chung/TESTER-20261011/local-install-receipt.json).

## 1. Cấu hình và phạm vi

MacBook Pro, **Apple M1 Pro / 32 GiB**, macOS **27.0.1 (26A434)**, Xcode **27.0 (27A266a)**, Apple Silicon arm64, Retina 2×. Workspace native quan sát 1280×800 pt; Settings có kích thước riêng. Không có máy macOS14, màn hình non-Retina hay M1/16GB để chứng nhận trong lượt này.

Build/root ngoài repository: `$BUILD_ROOT = ~/Library/Developer/PhotoAxisBuilds/83990cd22abb`; logs và xcresult nguyên bản ở `$BUILD_ROOT/tester-20261011` và `$BUILD_ROOT/test-results`. Bản trong Git đã bỏ home path, device ID và temp path. Bộ thử gồm fixture tự tạo trong repo và một chân dung NASA có provenance; không dùng ảnh/hồ sơ cá nhân của người dùng. Không gửi job giấy, không push/CI remote/deploy/phát hành DMG21.

Lượt tự động cuối chạy khoảng 13:34–13:39; native QA hoàn thiện sau khi tiếp tục công việc khoảng 18:20–18:34 cùng ngày. Timestamp chính xác nằm trong log/manifest/receipt. Không gộp timestamp của lượt trước thành lượt mới.

## 2. Kết quả chạy thực tế

| Lượt / cơ chế | Tổng | PASS | FAIL | SKIP | Kết luận |
|---|---:|---:|---:|---:|---|
| Baseline build20, full Debug | 323 | 315 | 1 | 7 | Một Telex FAIL; sáu benchmark và một portrait fixture SKIP |
| Hai ca hồi quy mới trước sửa | 2 | 0 | 2 | 0 | 8 assertion fail, tái hiện hai lỗi vùng chọn |
| Hai ca hồi quy mới sau sửa | 2 | 2 | 0 | 0 | Giữ vùng cũ khi Esc, dừng tracking khi ⌘D |
| Final build21, full Debug | 325 | 318 | 1 | 6 | Portrait thật đã chạy PASS; sáu benchmark opt-in |
| Final Release benchmark | 6 | 6 | 0 | 0 | Thực sự đo, không SKIP |
| **Inventory duy nhất sau join** | **325** | **324** | **1** | **0** | Join target + identifier; Release thay SKIP, không cộng rerun |
| Release tooling/policy Python, ngoài 325 | 18 | 18 | 0 | 0 | Guard phát hành/check script/download/checksum/signing policy |

Core **67 PASS**; App full Debug **251 PASS / 1 FAIL / 6 SKIP**, sau benchmark **257 PASS / 1 FAIL / 0 SKIP**. Các ca cũ có tên Investigation vẫn là hồi quy backend/project cũ; không có nghĩa menu hoặc gói Điều tra đã được mở lại.

Release production build, strict ad-hoc signature, project generation, plist và localization **844 khóa VI/EN, 617 tham chiếu** PASS. Debug `scripts/check.sh` vẫn trả exit **65** vì FAIL Telex; không đổi expectation, loại ca hay chuyển lỗi thành SKIP để làm xanh kết quả.

Lệnh chính đã chạy (đường log cụ thể xem bằng chứng):

```bash
# Các lệnh được chạy ở các shell riêng; check.sh trả exit65 do Telex FAIL.
# Shell bash; environment.sh thiết lập toolchain/build root ngoài checkout.
source scripts/environment.sh
# Bật fixture chân dung cho runner full Debug.
export PHOTOAXIS_IDPHOTO_PORTRAIT="$PHOTOAXIS_BUILD_ROOT/id-photo-qa/nasa-S69-31741.jpg"
export PHOTOAXIS_IDPHOTO_EVIDENCE="$PHOTOAXIS_BUILD_ROOT/tester-20261011/vision"
export TEST_RUNNER_PHOTOAXIS_IDPHOTO_PORTRAIT="$PHOTOAXIS_IDPHOTO_PORTRAIT"
export TEST_RUNNER_PHOTOAXIS_IDPHOTO_EVIDENCE="$PHOTOAXIS_IDPHOTO_EVIDENCE"
bash scripts/check.sh
bash scripts/benchmark.sh
bash scripts/build.sh Release
python3 -m unittest discover -s Tests/ReleaseTooling -v
```

Các targeted regression chạy qua `xcodebuild -only-testing:PhotoAxisAppTests/EssentialToolsLiveTests/testEscapeCancelsSelectionGestureAndRetainsPreviousSelection -only-testing:PhotoAxisAppTests/EssentialToolsLiveTests/testCommandDStopsSelectionGestureWithoutResurrectingSelection`. Result bundles:

- Baseline: `PhotoAxis-20261011-132752-67794.xcresult`; `Benchmark-20261011-132929-68434.xcresult`.
- Before/after fix: `TesterSelectionBefore-20261011.xcresult`, `TesterSelectionAfter-20261011.xcresult`.
- Final: `PhotoAxis-20261011-133403-70338.xcresult`; `Benchmark-20261011-133545-71151.xcresult`.

## 3. Hai lỗi đã sửa

| ID / mức ảnh hưởng | Tái hiện trước sửa | Sửa và bằng chứng sau sửa |
|---|---|---|
| BUG21-01 / P2 | Có vùng chọn đã đóng; bắt đầu vùng chữ nhật/elip/đa giác mới; Esc xóa cả vùng cũ thay vì chỉ hủy thao tác mới. Native VI build20 mất tam giác cũ. | Kiểm `hasActiveGesture` rồi hủy draft/tracking; giữ vùng chọn đã chốt. Esc khi không có gesture vẫn bỏ chọn như trước. Regression VI/EN × ba công cụ PASS; native polygon VI/EN Release21 PASS. |
| BUG21-02 / P2 | Trong drag chọn, ⌘D bỏ vùng nhưng tracking chưa dừng; drag/up muộn có thể dựng lại vùng chọn. | ⌘D gọi `selecting.cancel()` trước khi xóa vùng/draft. Regression ba công cụ và đa giác mới không cộng lại vùng cũ PASS. Native ⌘D trên vùng đã đóng PASS; held-mouse shortcut chưa được mô phỏng bằng thiết bị thực. |

[Code con trỏ/keyboard](../../Sources/PhotoAxisApp/NativeWorkspace/DocumentCanvasView.swift), [trạng thái gesture](../../Sources/PhotoAxisApp/NativeWorkspace/PixelSelectionInteraction.swift), [hai ca hồi quy](../../Tests/PhotoAxisAppTests/EssentialToolsLiveTests.swift). Model, nguồn và History không thay khi chọn/hủy vùng. Không thêm dependency, mô hình AI hay tính năng ngoài phạm vi đã chốt. Tổng file app tăng **144 byte** so với build20.

[Log trước sửa](bang-chung/TESTER-20261011/selection-before.log), [log sau sửa](bang-chung/TESTER-20261011/selection-after.log), ảnh `before-escape-*` và `native21-escape-keeps-selection.png` lưu riêng binary trước/sau.

## 4. Native QA và đầu ra độc lập

QA VI tối và EN sáng dùng bundle ID riêng, tránh thay cài đặt của người dùng. UUID app + Core framework của hai bản QA21 khớp Release21; hash executable khác vì bundle ID/chữ ký khác, không nhận các bản đó có cây file hoàn toàn bằng production. Baseline QA20 UUID `0CC24969-CF13-3D55-83BF-694DE164F3B1` chỉ dùng tái hiện trước sửa.

| Nhóm | Kết quả đã quan sát | Giới hạn |
|---|---|---|
| Vùng chọn | VI/EN Enter đóng polygon, Esc hủy draft mới giữ vùng cũ; VI ⌘D bỏ chọn. Saved/History giữ đúng. | Delayed mouse-up chỉ có hosted regression; chưa full native mọi modifier/size/tool. |
| Làm mờ/che | Khoanh một vùng trên ảnh đang mở, preview đen trực tiếp; ⌘P bị chặn khi preview chưa chốt; Apply/Undo/Redo/Save đúng. | Ca native solid-cover này không chứng nhận mọi blur/pixelation/face detector/full quota; toàn bộ automatic UtilityPrivacy đã chạy. |
| In | Số ảnh/trang 0 khóa output; 2 mở output; Save PDF một trang A4 có hai bản canvas đã che. | Không máy in vật lý/driver/giấy/màu; không suy kích thước PDF thành kích thước bản giấy. |
| Bảng ảnh | Thêm canvas ba lần, hai ảnh/trang→hai trang; title/note/caption sửa và giữ; lưu preset riêng rồi xuất PDF. | Native rename/delete/chọn preset khác chưa rerun; automatic preset validation/round-trip/privacy đã chạy. |
| OCR | Toàn ảnh đúng bốn dòng; ROI `(25,16,1435,420)` đúng ba dòng, bỏ dòng ngoài vùng, HỒ đúng. TXT UTF-8 đối chiếu exact PASS. | Một fixture/ROI; lỗi dấu HÒ ở build18 không tái hiện trên vùng mới, chưa có sửa engine hay chứng nhận độ chính xác tổng quát. |
| Cài đặt | Mở cả bảy nhóm; Tối/Sáng/Theo hệ thống áp dụng trực tiếp; tìm không dấu `phuc hoi` ra nội dung phục hồi. | Không reset preference người dùng; chưa toàn bộ phím tắt/VoiceOver/layout nhỏ trên máy đích. |
| Save/Open VI–EN | EN mở dự án VI ở Saved, cover khóa giữ nguyên; Save As tất cả ZIP entries và model **nguyên byte bằng nhau**. | `.paxis` vẫn giữ source; dùng đầu ra đã tổng hợp để chia sẻ bảo mật. |
| Quit | Hai tab (một Saved, một fixture chưa lưu), Cancel giữ cả hai; sau đó quit bình thường trên fixture sở hữu bởi QA. | Không mọi session crop/transform/export đồng thời. Có transient quan sát modal trước khi click; tái tạo ca và kiểm trực tiếp, không chẩn đoán thành mất dữ liệu sản phẩm. |
| Resize cửa sổ | Hai drag góc/cạnh được gửi nhưng geometry không đổi. | **CHƯA KIỂM CHỨNG** minimum-window thật; không lấy tool success làm PASS. Hosted layout tests PASS là phạm vi khác. |

[Native 24 mục có bằng chứng và giới hạn](bang-chung/TESTER-20261011/native-qa.json), [audit ZIP/model/preset/OCR/PDF](bang-chung/TESTER-20261011/native-output-audit.json). Brush/Clone/Scan/ảnh thẻ/Curves/mask và các nhóm còn lại đều có hồi quy tự động hiện hành; chưa chạy mọi tương tác của các nhóm này bằng con trỏ thật trong đợt native hôm nay.

### Kiểm PDF và dự án

Đã render **tất cả ba trang** bằng Poppler và xem trực quan theo quy trình `pdf:pdf`: hai trang Bảng ảnh, một trang In. Bảng ảnh A4 `595.276×841.89 pt`; bản Quartz In `595×842 pt`, rounding theo driver, trong sai số 0.51 pt đã chấp nhận ở oracle. Nội dung được dàn đúng, cả các ảnh đều có vùng che, caption trang hai và footer 1/2–2/2 đúng; không cắt chữ trong ba trang đã xem. Không chứng nhận mọi caption dài/font/giấy.

PDF tổng hợp thành raster một ImageXObject/trang, không text layer, form hay file đính kèm. Dự án có hai lớp image + hình chữ nhật đen khóa, giữ byte nguồn SHA-256 `8edc84ccc6009f065b033ca26cc1bc25e13d5879571d1faffa6b64420105f765`. Project thử này dùng `formatVersion=1` vì không chứa payload mask/Curves mới; ứng dụng đọc schema1–6. Preset QA chỉ có ID/tên/cấu hình `perPage=2`, landscape, showsFileNames; không lưu ảnh/path/title/note/caption.

- [Bảng ảnh PDF hai trang](bang-chung/TESTER-20261011/native21-sheet.pdf), SHA-256 `cf1a70eb4dcbc587609f21a8e30ad6d8c21818d9bac25484502bf372dbacd887`.
- [In PDF một trang](bang-chung/TESTER-20261011/native21-print.pdf), SHA-256 `579f4e98fcfc7b365327c6d1e3057fc85710f8d8bf06c04b2102fb8e1c4e5d06`.
- [Dự án VI](bang-chung/TESTER-20261011/native21-privacy.paxis), [EN round-trip](bang-chung/TESTER-20261011/native21-en.paxis), [TXT whole](bang-chung/TESTER-20261011/native21-ocr.txt), [TXT ROI](bang-chung/TESTER-20261011/native21-ocr-roi.txt).

## 5. Chân dung Vision thật — mục SKIP trước đã chạy

Dùng lại [chân dung NASA S69-31741](https://www.nasa.gov/image-article/official-portrait-of-neil-armstrong/) đã có ngoài repo; SHA-256 kiểm lại `1cb000ea1005dc2b63bc0593e86a371b95105a9e1c989876b7dbd1874837714c`. [Hướng dẫn sử dụng ảnh NASA](https://www.nasa.gov/nasa-brand-center/images-and-media/) được đọc lại ngày 11/10; mục đích kiểm thử phần mềm, không quảng cáo/endorsement hay nhận dạng danh tính. Không commit chân dung gốc hoặc output chân dung.

`IDPhotoTests.testRealVisionPortraitPreservesOpaqueForegroundAndExportsTransparentBackground` **PASS**, ảnh 1041×1325: **579.713 pixel opaque giữ nguyên**, 761.402 pixel trong suốt, 38.210 pixel mép partial. Audit độc lập dùng Apple ImageIO decode→RGBA8 sRGB và PNG xuất: **0 opaque pixel đổi, max channel difference 0**.

Đối chiếu đầu tiên bằng Pillow decode JPEG cho sai khác (max43, p99=4 trên đo ngoài Git). Không giấu kết quả: [diagnostic Pillow](bang-chung/TESTER-20261011/vision-independent-audit.json) vẫn lưu `opaqueRGBAEqualPillowDecodedSource=false`; kiểm lại bằng **cùng system decoder/color pipeline** cho oracle phù hợp và [ImageIO độc lập](bang-chung/TESTER-20261011/vision-imageio-audit.json) PASS. Điều này không chứng nhận pixel JPEG bằng nhau giữa các decoder hoặc độ chính xác trên mọi tóc/kính/vai/phông xanh. [Provenance](bang-chung/TESTER-20261011/portrait-fixture-provenance.json).

## 6. Hiệu năng và cảnh báo còn lại

[Raw samples cuối](bang-chung/TESTER-20261011/final-metrics/), [baseline](bang-chung/TESTER-20261011/baseline-metrics/), [tổng hợp](bang-chung/TESTER-20261011/benchmark-summary.json). Năm lượt open/export, 100 frame mỗi worker interaction, hosted presentation 148 unique presents; không suy thành input-to-present của người dùng.

| Đo Release21 | Median | p95 / tối đa | Phạm vi |
|---|---:|---:|---|
| Mở 24MP JPEG | 0.09755 s | 0.10116 s | Worker→usable viewport bitmap, không Save/Open panel hoặc desktop present |
| Xuất PNG 24MP | 0.37502 s | 0.38540 s | Xuất dữ liệu tổng hợp |
| Pan worker | 10.62 ms | 13.60 ms | Synthetic 10 lớp, viewport sampling half scale |
| Zoom worker | 11.09 ms | 13.61 ms | Như trên |
| Slider worker | 9.79 ms | 12.03 ms | Như trên |
| Góc phối cảnh worker | 19.09 ms | 21.94 ms | Full-quality settle p95 68.64 ms |
| Bảng ảnh cold/warm worker | 218.09 / 2.33 ms | 224.58 / 10.08 ms | 6 ảnh/90PPI; warm100 mẫu có max223.97ms, không giấu outlier |
| Làm mờ worker | 1.89 ms | 8.86 ms | 5 vùng trên preview2000px |
| Chuẩn bị OCR toàn ảnh/ROI | 18.10 / 12.86 ms | 21.00 / 16.14 ms | **Không gồm Vision nhận dạng** |

Hosted MTKView pan **48.22–54.36 FPS**, request-to-present median34.11ms / p95**43.00ms**, max115.39ms. View visible/unoccluded nhưng appActive=false/windowKey=false; chưa đạt/chứng nhận native60FPS. Chuỗi scope cũ trong `interactions.json` nhắc desktop locked là mô tả static của harness; desktop đã mở khi QA hôm nay, nhưng phép đo vẫn synthetic, không có timestamp input phần cứng.

Stress năm vòng: mỗi tài liệu40MP/50lớp/120MP nguồn, năm tab; PNG40MP **1.4361s**, recovery hoàn tất năm tab **10.5712s**. Cache decoded về0 mỗi lần đóng. RSS sau đóng khoảng2.26–2.33GiB, high-water2.665GiB, allocator/driver vẫn giữ tài nguyên; **không kết luận leak-free hoặc tải nhiều giờ/M1-16GB**. Fix keyboard không phải tối ưu engine; chênh lệch ngắn giữa hai lần đo không được nhận là cải thiện hiệu suất.

Full Debug cuối **0** `Unable to simultaneously satisfy constraints`; Release benchmark **0**. Metal `MDB_MAP_FULL` vẫn có (616 dòng Debug,390 benchmark), **một runtime QoS warning** tại ExportTests còn; log synthetic gain-map ImageIO cũng giữ nguyên dù ca PASS. Đếm dòng không phải số bug độc lập. [Diagnostic summary](bang-chung/TESTER-20261011/diagnostics-summary.json).

## 7. Release21 đã cài và xác minh

Release cuối build bằng cấu hình production sau benchmark testability; UUID **`ACCA4E72-0C86-3AD0-B6FE-1CFFD3004DEB`**, arm64/minOS14, ký ad-hoc local, **không Hardened Runtime/Developer ID/notarized**. Source fingerprint **`7789d97fe1089fa50bd3925676b9e462949487ec13b48478b03c20c1b729c7dd`**.

- `/Applications/PhotoAxis.app` version1.0.0/build21, executable/Core/cây file gồm byte/mode/symlink/chữ ký strict **khớp Release**.
- App mở native, Cài đặt thấy **1.0.0 (21)**; VI/Theo hệ thống/cm giữ nguyên. Welcome không tài liệu; để bản mới mở tại đây cho người dùng.
- Backup20: `$BUILD_ROOT/InstalledBackups/2026-10-11-183241-build20-before-tester21/PhotoAxis.app`. Backup19 và build20 trước sửa bố cục vẫn giữ.
- Trước thay: AX main app trống, Quit bình thường, kiểm process đã dừng trước staging và replacement. Có staging/rollback và đối chiếu cây file; không force quit/xóa recovery hoặc tài liệu người dùng.
- App regular-file bytes **6.967.360**, executable4.324.832 byte. SHA executable `49b07ce3c09661454a6e6e435c78f1a1f1a67fb4d6877c88a6d8d9dd1a2c46db`; Core `6562285589f4639714839cecfd87d6f925bc869620a30b6a2eee5942caa20f0a`.

[Manifest](bang-chung/TESTER-20261011/build-manifest.json), [receipt](bang-chung/TESTER-20261011/local-install-receipt.json), [Settings native](bang-chung/TESTER-20261011/installed21-settings.png). Handover kiểm hash JSON/log/link/checksum/source fingerprint, không rerun suite đã đạt sau chỉnh tài liệu.

## 8. Nội dung chưa hoàn thiện để public

**325 ca đã chạy ≠ mọi trường hợp vận hành hoặc toàn bộ nghiệm thu A01–A43.** [43 mục qualification](bang-chung/TESTER-20261011/acceptance-qualification.json) giữ quyết định lịch sử, không tự tick theo số unit test. Mốc **19/43 PASS thuộc build3**; build21 chưa chứng nhận toàn bộ.

1. **A22/Telex — FAIL/PARTIAL:** synthetic nhập `tieengs vieetj `, mong đợi `tiếng việt `. Đối chứng NSTextView AppKit nguyên bản cũng cho ASCII cùng input source. Cần kiểm phần cứng/WindowServer Telex, VNI và marked-text composition; không sửa app bằng chuyển chuỗi riêng hoặc paste để thay phép thử.
2. **Native/máy đích — CHƯA KIỂM CHỨNG:** full pointer/resize tối thiểu/1440×900, phím tắt/session/cancel/recovery/VoiceOver, macOS14/non-Retina/M1-16GB, cross-display. Đợt native hôm nay có scope cụ thể, không thay gate này.
3. **Dữ liệu/quota/In — PARTIAL:** có positiveVision một ảnh và OCR fixture/ROI đúng; còn nhiều scan50trang, portrait/phông xanh thật, full quota từng tool/Bảngảnh100×4MP/PDF256MiB, giấy và máy in/driver thực.
4. **Hiệu năng — PARTIAL:** worker goals/stress ngắn PASS; hosted chưa60FPS, physical-input/longrun/RAMmáy16GB và Metal/QoS còn mở.
5. **Đóng gói public — BLOCKED_EXTERNAL/CHƯA KIỂM CHỨNG:** publisher/Team/Developer ID, Hardened Runtime, notarizationAccepted/staple, Gatekeeper download và cài sạch/upgrade trên OS đích, CI remote/binary/sourceGPL/DMG21/website đúng phiên bản hiện hành chưa thực hiện trong chặng này.

Gói thiết yếu đã triển khai; bước tiếp theo là qualification các điều kiện còn mở và xử lý lỗi có bằng chứng, không tự tăng phạm vi tính năng. Không cần người dùng duyệt lại hai sửa lỗi/release local đã giao. [Tiến độ](../TIEN_DO_TRIEN_KHAI.md), [KNOWN_ISSUES](../KNOWN_ISSUES.md), [Readiness](../READINESS_PUBLIC.json), [ma trận](../MA_TRAN_NGHIEM_THU.md).

## 9. Tất cả nhóm ca tự động

Nhóm theo target + suite; SwiftTesting không có slash được gom chung. Bảng dưới sau join Release, tổng đúng325,45nhóm. [JSON từng nhóm](bang-chung/TESTER-20261011/suite-summary.json) và inventory có identifier/thời lượng/kết quả Debug + Release cho từng ca.

| Target / nhóm ca | Tổng | PASS | FAIL | SKIP sau chạy Release |
|---|---:|---:|---:|---:|
| PhotoAxisAppTests / AcceptanceWorkflowTests | 1 | 1 | 0 | 0 |
| PhotoAxisAppTests / BasicToolsLiveTests | 6 | 6 | 0 | 0 |
| PhotoAxisAppTests / BasicToolsWorkspaceTests | 3 | 3 | 0 | 0 |
| PhotoAxisAppTests / BenchmarkTests | 6 | 6 | 0 | 0 |
| PhotoAxisAppTests / ContentEditingTests | 8 | 7 | 1 | 0 |
| PhotoAxisAppTests / CropEditingTests | 4 | 4 | 0 | 0 |
| PhotoAxisAppTests / DocumentAppTests | 10 | 10 | 0 | 0 |
| PhotoAxisAppTests / EssentialToolsLiveTests | 16 | 16 | 0 | 0 |
| PhotoAxisAppTests / ExportTests | 7 | 7 | 0 | 0 |
| PhotoAxisAppTests / IDPhotoTests | 13 | 13 | 0 | 0 |
| PhotoAxisAppTests / ImageAdjustmentTests | 5 | 5 | 0 | 0 |
| PhotoAxisAppTests / InvestigationAnalysisTests | 12 | 12 | 0 | 0 |
| PhotoAxisAppTests / InvestigationWorkflowTests | 20 | 20 | 0 | 0 |
| PhotoAxisAppTests / LayerEditingTests | 6 | 6 | 0 | 0 |
| PhotoAxisAppTests / MultiLayerPerspectiveTests | 6 | 6 | 0 | 0 |
| PhotoAxisAppTests / OpenImageCursorTests | 10 | 10 | 0 | 0 |
| PhotoAxisAppTests / PaintLiveTests | 11 | 11 | 0 | 0 |
| PhotoAxisAppTests / PerformanceRegressionTests | 12 | 12 | 0 | 0 |
| PhotoAxisAppTests / PerspectiveEditingTests | 7 | 7 | 0 | 0 |
| PhotoAxisAppTests / PreferencesAppearanceTests | 7 | 7 | 0 | 0 |
| PhotoAxisAppTests / PresentationMeasurementTests | 3 | 3 | 0 | 0 |
| PhotoAxisAppTests / PrintTests | 19 | 19 | 0 | 0 |
| PhotoAxisAppTests / ProjectDocumentTests | 6 | 6 | 0 | 0 |
| PhotoAxisAppTests / RecoveryTests | 7 | 7 | 0 | 0 |
| PhotoAxisAppTests / ScanTests | 8 | 8 | 0 | 0 |
| PhotoAxisAppTests / SettingsRedesignTests | 7 | 7 | 0 | 0 |
| PhotoAxisAppTests / UtilityPrivacyTests | 21 | 21 | 0 | 0 |
| PhotoAxisAppTests / ViewportSamplingTests | 2 | 2 | 0 | 0 |
| PhotoAxisAppTests / WorkspaceRefinementTests | 7 | 7 | 0 | 0 |
| PhotoAxisAppTests / WorkspaceTests | 8 | 8 | 0 | 0 |
| PhotoAxisCoreTests / BasicToolsTests | 5 | 5 | 0 | 0 |
| PhotoAxisCoreTests / ContentTests | 3 | 3 | 0 | 0 |
| PhotoAxisCoreTests / CropGeometryTests | 5 | 5 | 0 | 0 |
| PhotoAxisCoreTests / DocumentTests | 4 | 4 | 0 | 0 |
| PhotoAxisCoreTests / EssentialToolsTests | 6 | 6 | 0 | 0 |
| PhotoAxisCoreTests / ExportOptionsTests | 1 | 1 | 0 | 0 |
| PhotoAxisCoreTests / ImageAdjustmentTests | 2 | 2 | 0 | 0 |
| PhotoAxisCoreTests / InvestigationTests | 11 | 11 | 0 | 0 |
| PhotoAxisCoreTests / LayerHistoryTests | 5 | 5 | 0 | 0 |
| PhotoAxisCoreTests / MultiLayerGeometryTests | 2 | 2 | 0 | 0 |
| PhotoAxisCoreTests / PaintTests | 5 | 5 | 0 | 0 |
| PhotoAxisCoreTests / PerspectiveGeometryTests | 6 | 6 | 0 | 0 |
| PhotoAxisCoreTests / ProjectFormatTests | 4 | 4 | 0 | 0 |
| PhotoAxisCoreTests / ScanModelTests | 2 | 2 | 0 | 0 |
| PhotoAxisCoreTests / SwiftTesting | 6 | 6 | 0 | 0 |
