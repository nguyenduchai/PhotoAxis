# Kiểm thử toàn ứng dụng và debug — 07/10/2026

## Kết quả

Bản kiểm thử cuối là PhotoAxis **1.0.0 (18)**, macOS native, arm64. Đã chạy toàn bộ **295 ca hiện có**: **288 PASS / 1 FAIL Telex / 6 SKIP benchmark opt-in**. Sáu benchmark được chạy bằng scheme Release riêng: **6 PASS / 0 FAIL / 0 SKIP**. Hợp theo identifier duy nhất: **294 PASS / 1 FAIL**. Kết quả và provenance được ghi trong thư mục bằng chứng. Không chuyển lỗi Telex thành expected-failure hoặc bỏ qua để làm xanh suite.

Host: macOS 27.0.1, Xcode 27, M1 Pro, RAM 32 GiB, Retina 2×. Kết quả này không thay nghiệm thu macOS 14, M1 16 GB hoặc màn hình non-Retina. 19/43 ca nghiệm thu là mốc build 3 lịch sử; 295 unit/hosted tests không tương đương 43 ca nghiệm thu sản phẩm.

## Lỗi tìm được và sửa

| Lỗi | Cách tái hiện và ảnh hưởng | Sửa và hồi quy |
| --- | --- | --- |
| QA-01 — đầu ra khi preview chưa chốt | Chọn vùng che hoặc tách nền nhưng chưa Apply, rồi Save/Export/Print. Snapshot đầu ra có thể vẫn là ảnh trước xử lý; native build 15 đã tái hiện Print chưa che. | Chặn Save, Save As, Export và Print; hiện yêu cầu Apply/Cancel ở panel. Hai ca hồi quy kiểm pending/async/commit/cancel, model, History và nguồn. Native build 16 kiểm ba shortcut, Apply, Undo/Redo, Save As, export PNG, in PDF và reopen. |
| QA-02 — bị kẹt vì chiều rộng sai ở chế độ khác | Nhập -3 hoặc chữ trong Custom Width, đổi sang Fit/Actual. Trường đã disabled vẫn khiến PDF/Print disabled. | Chỉ validate chiều rộng ở chế độ Custom. Hồi quy rỗng/chữ/âm/quá lớn và đổi qua lại; native xác nhận Fit/Actual dùng được, Custom vẫn từ chối giá trị sai. |
| QA-03 — khoảng cách dấu cắt không được giải thích | Nhập gap 0 mm và bật crop marks: engine tăng gap để các dấu không chồng nhau nhưng UI không nói rõ. | Summary VI/EN hiển thị khoảng cách thực 3,53 mm. Giữ kích thước ảnh; hồi quy bật/tắt dấu và audit PDF độc lập. |
| QA-04 — In bảng ảnh lưu PDF báo đã gửi máy in | Native macOS Save as PDF tạo đủ hai trang, nhưng thông báo PhotoAxis nói đã chuyển lệnh in. | Phân biệt `.save`, spool và cancel bằng jobDisposition. Thêm ca hồi quy ba kết quả; native cuối xác nhận PDF được lưu. |
| QA-05 — OCR còn lời nhắc mở ảnh | Mở ảnh rồi vào OCR: nút đã enabled nhưng trạng thái vẫn “Mở ảnh để sử dụng…”. | Đồng bộ trạng thái sẵn sàng khi mở ảnh/kết thúc draft; giữ kết quả và thông báo lỗi. Ca hồi quy VI/EN mở/draft/cancel/close/error. |
| QA-06 — hướng dẫn Tẩy gây hiểu nhầm | UI Eraser vẫn dùng hướng dẫn Brush “vẽ trên lớp nét riêng”, mặc dù Tẩy tác động lớp paint đang chọn. | Hướng dẫn riêng VI/EN mô tả đúng lớp đang chọn và giới hạn ảnh/chữ/shape. Không đổi thuật toán/pixel/History; kiểm native và localization. |

Ba commit sản phẩm: `4f40b47` (build 16: guard preview, print validation/gap và chẩn đoán/quota tests), `2be9f2b` (build 17: trạng thái OCR/PDF bảng ảnh) và `e91fd0d` (build 18: hướng dẫn Tẩy). Tổng cộng **8 ca mới**: 4 ca hồi quy UI/in, 2 ca guard preview, 1 đối chứng IME và 1 ca quota. Danh sách từng ca trong evidence là nguồn đối chiếu chính xác.

## Phạm vi ca kiểm thử

Inventory ghi từng test identifier, target và PASS/FAIL/SKIP. Full suite gồm 61 Core và 234 App tests; bao phủ model/schema/ZIP/quota, import EXIF/alpha/P3/HEIC/HDR, tài liệu/tab/Undo/Redo/save/recovery, layer/transform/crop/perspective, chữ/hình dạng, adjustments/live preview, Brush/Clone/Eraser/selection/eyedropper, Scan/batch/rollback, utilities/OCR/bảng ảnh/privacy, ảnh thẻ/Vision/phông xanh, in ảnh/PDFKit, preferences/localization/workspace và performance regressions. Một số backend điều tra legacy còn ca tương thích dữ liệu; các chức năng đã bỏ không được coi là UI sản phẩm đang cung cấp.

Đã bổ sung kiểm thử **100 ảnh → 17 trang A4**, từ chối ảnh thứ 101, và boundary byte preflight **8 × 16 MiB = 128 MiB** đạt / 9 ảnh bị từ chối. Fixture 100 ảnh nhỏ chứng minh số lượng/phân trang; payload byte preflight không giải mã. Chưa qualification 100 ảnh mỗi ảnh 4 MP hoặc PDF sát 256 MiB trên máy đích.

Release tooling: **18 Python tests PASS**. Project inventory, plist, localization **755 khóa VI/EN / 581 references**, diff whitespace và Release build được kiểm. 

## Native và đầu ra độc lập

Native dùng CUA trên app đã cài; bằng chứng build 15 tái hiện, build 16/17 hồi quy và workflow, build 18 xác nhận cuối ghi riêng UUID trong `native-qa.json`. Không gán screenshot build 16/17 cho binary 18. Chỉ dữ liệu QA/fixture được mở; đóng bình thường và không bỏ tài liệu cá nhân.

Build 16 đã kiểm ⌘P/live settings/100 ảnh không vừa/gap/crop marks; macOS N-up 2 bị từ chối và không tạo PDF; macOS Save PDF 1 page/100% thành công. Privacy draft chặn ⌘P/Save As/Export; Apply → Undo → Redo → Save As → PNG/PDF → close/reopen đúng. Bảng ảnh thêm ba snapshot, reorder/caption, hai ảnh/trang → hai trang; native PDFKit và export PDF. OCR whole image và ROI → Save TXT.

`audit-outputs.py` dùng Poppler 300 DPI, pypdf, NumPy và kiểm ZIP/SHA độc lập. Hai PDF 8 ảnh đúng A4, mỗi raster nguồn 354×472; ink kích thước chênh ≤2 pixel do antialias. Không selectable text/embedded files/bitmap lớp gốc ẩn. PDF privacy/bảng ảnh chỉ chứa raster đầu ra. PNG privacy có vùng 85×111 tại (181,82) đen opaque; pixel ngoài vùng giữ nguyên. Hai project nguồn 3×4/4×6 giữ SHA; `.paxis` đã che vẫn giữ nguồn để chỉnh sửa, không dùng làm bản chia sẻ đã che.

OCR cả ảnh đọc đúng bốn dòng fixture. ROI loại được dòng ngoài vùng nhưng nhận **“HÒ SƠ ĐIỀU TRA”** thay vì **“HỒ SƠ ĐIỀU TRA”**. Ca phạm vi ROI đạt; độ chính xác dấu là **PARTIAL**, cần người dùng kiểm/sửa văn bản. Không tự sửa OCR theo nội dung mong đợi.

Native build 17 trên app cài Applications xác nhận QA-01/02/03/04/05, In bảng ảnh → PDF hai trang, OCR ready/empty. QA English cùng compiled UUID/Core kiểm 4×6/sáu bản/PDF, Sáng→Tối→Theo hệ thống, Saved không đổi; Brush stroke→Undo Saved→Redo Unsaved, Clone source bằng Option-Return→stamp, Eraser tạo erase stroke trên lớp Clone. Save As `en-paint.paxis` có 5 lớp, assets hash/ZIP kiểm độc lập. Thước cm không cắt chữ ở hai kích thước cửa sổ đã xem; chưa chứng nhận mọi minimum/window/device.

Native build 18 cuối đã mở lại dự án 5 lớp ở trạng thái Saved; kiểm hướng dẫn Tẩy VI/EN, OCR sẵn sàng, chiều rộng sai rồi đổi Fit/Actual, khoảng cách dấu cắt và PDF sáu ảnh 4×6. In bảng ảnh native tạo PDF hai trang và thông báo đúng. Ba shortcut đầu ra bị chặn khi vùng che còn preview; Cancel giữ tài liệu Saved. Audit cuối `native-build18-output-audit.json` xác nhận A4/raster/kíchthước/nocopytext/noembeddedfiles. Các bằng chứng build 17 giữ đúng phạm vi phiên bản đã chạy.

## Hiệu năng

Sáu Release benchmark build18 đã thực thi; raw JSON/provenance ghi scope và UUID riêng. Open24MP max **0,094s**, PNG24MP max **0,357s**, recovery5tab **10,619s**, PNG40MP **1,327s**; worker p95 pan/zoom/slider/perspective **11,589/9,832/9,125/16,220ms**. Stress 40 MP/50 layer/120 MP nguồn riêng/5 tab × 5 vòng; cache decoded về 0 sau mỗi vòng; process high-water RSS **2.816.278.528B (~2685,81MiB)**. Cửa sổ floating hosted có 147 mẫu unique **49,21–56,15FPS**, request-to-present p95 **39,106ms**, app active/key/visible/unoccluded=true. Không đạt/chứng nhận native60FPS hay leak-free. Các số đo trong evidence là từ fixture synthetic và floating hosted MTKView; không dùng làm native/hardware qualification.

## Lỗi và nghiệm thu còn mở

- **IME/A22:** `testInstalledVietnameseInputContext` vẫn FAIL (`tieengs vieetj ` thay vì `tiếng việt `). Đối chứng in-process synthetic NSEvent với NSTextView nguyên bản: cả PhotoAxis và AppKit cùng firstResponder/Telex source nhưng đều không chuyển dấu. Chưa chứng minh nguyên nhân nằm ở app; chưa xác nhận đường hardware/WindowServer Telex/VNI/composition đầy đủ. Native paste không thay nghiệm thu bộ gõ.
- **PERF-01/02:** Metal `MDB_MAP_FULL` còn trong log; full cuối có một QoS priority-inversion warning tại ExportTests. Không xóa cache hệ điều hành/tắt warning để tạo PASS. Full-quota stress/cache về 0 không chứng nhận leak-free hoặc driver ổn định dài hạn.
- **PERF-03:** hosted benchmark/worker timing không thay native continuous physical-input/FPS/normal-window/macOS14/M1-16GB/non-Retina/long-run qualification.
- **Print:** máy in hiện có ngoại tuyến. Native PDF đạt không chứng nhận giấy thật, driver/khổ/lề/màu đa dạng, actual size sau printer, full40MP/RAM.
- **Scan/Paint/Privacy/IDPhoto:** còn bộ dữ liệu giấy/sách/chữ mảnh/chân dung/tóc/kính/nền thật đa dạng; full50page/fullquota/face-positive và máy đích. Positive Vision fixture được phép sử dụng đã thực thi, không bỏ qua.
- **Public:** thiếu Developer ID/notarization, cài sạch Gatekeeper/offline và đủ ma trận nghiệm thu. `releaseReady=false`; không push/CI remote/deploy trong lượt tester.

## Cài và bằng chứng

Release cuối được cài vào `/Applications/PhotoAxis.app`, bản cũ giữ để phục hồi; receipt ghi version/build/UUID/executable/Core/tree/signature. Bộ đo Release bật testability có UUID riêng, không giao nhầm app benchmark. UUID cuối `DC942D3B-4555-34D0-B945-C3C028E0430B`; cây app khớp Release. Các bước cài/native cuối nằm trong receipt/bằng chứng. Không giao app benchmark.

**Bản giao:** `~/Downloads/PhotoAxis-1.0.0-build18-arm64-local.dmg`, source tar.gz và SHA256SUMS cùng thư mục. Package/source checkout `ad0cf6b` sạch; 203 tracked build inputs khớp commit sản phẩm `e91fd0d`. Mount/payload/GPL/source notice/tree/codesign/detach/checksum và archive inputs PASS. DMG ký ad-hoc local, chưa public stable. [Receipt bàn giao](bang-chung/TESTER-20261007/delivery-receipt.json).

[Bằng chứng](bang-chung/TESTER-20261007/README.md), [tiến độ](../TIEN_DO_TRIEN_KHAI.md), [known issues](../KNOWN_ISSUES.md), [ma trận](../MA_TRAN_NGHIEM_THU.md).
