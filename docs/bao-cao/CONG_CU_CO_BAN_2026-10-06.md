# Công cụ cơ bản và workspace — 06/10/2026

**DONE triển khai và kiểm chứng local — PhotoAxis 1.0.0 (12).** Thực hiện khuyến nghị đã duyệt bằng AppKit/Core Image/Core Graphics trên ứng dụng native. Đây là phần mở rộng của đặc tả 1.0-draft.3; không đóng các gate nghiệm thu và phát hành còn mở. `releaseReady=false`.

## Các chức năng đã hoàn thành

| Nhóm | Hành vi thực tế | Bằng chứng |
|---|---|---|
| C01 Tẩy | E, dùng cỡ/độ cứng/độ đậm, vòng cọ; xóa alpha chỉ trong Paint đủ điều kiện. Một Undo cho một nét, Escape hủy. | Kiểm pixel opacity/ROI, model Undo/Redo; desktop vẽ ngang qua vùng chọn rồi tẩy đường giữa. |
| C02 Levels | Điểm đen/Trung gian/Điểm trắng, xem trực tiếp; bật/tắt/reset. Áp công thức sRGB mã hóa, giữ alpha. Histogram độ sáng nguồn, lấy mẫu cạnh tối đa 512 px. | Oracle pixel sai số ≤3/255, alpha/bypass; native nhập 18/1,4/255, Return chốt, lưu/mở lại. |
| C03 Căn và Guides | Bắt cạnh/tâm theo canvas, ngưỡng 6 pt đổi theo zoom/Retina; Option bỏ bắt; căn cạnh/tâm một lớp. | Hosted native gọi down/drag/up của CanvasEditing với tọa độ viewport trên máy Retina: Option, Undo và guide cleanup. Chưa kéo kiểm trên desktop trong lượt này. |
| C04 Thiết lập | Sao chép/dán toàn bộ chỉnh ảnh; tối đa 20 preset có tên, lưu/xóa qua giao diện, tồn tại qua mở lại. | Model persistence/copy/apply/Undo/locked/invalid tests; desktop lưu “Scan sáng” rồi khởi động lại kiểm menu. |
| C05 Xuất nhanh | Web JPEG ≤2048 px, quality 85, không phóng to; PNG gốc/alpha; PNG in 300 PPI giữ số pixel; sheet xem trước/chọn nơi lưu. | Model/controller tests; desktop xuất PNG trước Paint và PNG in sau Paint, ImageIO kiểm độc lập 640×480/300 PPI. Web JPEG chưa xuất riêng trên desktop. |
| C06 Vùng chọn | M chữ nhật, Shift+M elip, Shift vuông/tròn, ⌘D bỏ chọn; giới hạn Brush/Clone/Tẩy, clip nằm trong từng nét đã chốt. | Hosted native coordinates/Shift/tab/pan và pixel rect/ellipse; desktop Brush/Tẩy theo ROI chữ nhật, bỏ chọn, lưu/mở lại. |
| C07 Màu | Eyedropper 1×1/3×3/5×5, trung bình theo alpha; 8 màu gần đây, dùng lại/lưu. | Pixel oracle/edge samples, persistence, không ghi preferences hoặc tạo lại swatch khi chỉ pan/zoom. |
| C08 Workspace | Tập trung mặc định: Thuộc tính/Lớp/Lịch sử chung panel; Đầy đủ: Inspector và Lớp cùng hiện; lưu lựa chọn. Giữ Tối/Sáng/Theo hệ thống. | Hosted tạo cửa sổ VI/EN ở 1100×700 pt, kiểm đổi panel và NSSlider bằng NSEvent/một Undo; desktop cả hai bố cục, VI Full tồn tại sau khởi động lại, ảnh VI/EN Release cuối. |
| C09 Lưu dự án | Schema 5 cho Levels không trung tính/nét erase/nét có clip; đọc schema 1–4, không cho payload mới giả phiên bản cũ. | Core validation, save/recovery/Undo/Redo và asset byte identity; desktop .paxis ZIP/CRC/schema/source audit. |

[Phạm vi](../DAC_TA_CONG_CU_CO_BAN.md), [hướng dẫn sử dụng](../HUONG_DAN_CONG_CU_CO_BAN.md).

## Sửa lỗi phát hiện trong quá trình triển khai

- Sửa histogram: ảnh decode đã giảm kích thước được đưa lại về tọa độ nguồn; bước histogram phải giảm mẫu riêng để giữ giới hạn 512×512. Bài kiểm đếm bin và giới hạn pixel đã đạt.
- Cập nhật kiểm tra cursor cho 12 bitmap công cụ khác nhau sau khi thêm Tẩy và hai kiểu vùng chọn; không giữ kỳ vọng 9 bitmap của bộ công cụ cũ.
- Đưa ba hàng Levels lên trước phơi sáng/màu để dùng được ở panel thấp; giữ ID/tag cũ cho điều khiển sẵn có.
- Sửa tooltip VI/EN: Levels 0–255 và gamma 0,1–10, thay mô tả cũ nói tất cả thông số là phần trăm.
- Tránh lưu recent colors và tạo lại ảnh màu khi chỉ pan/zoom; dùng cache và worker histogram theo source ID, bỏ kết quả lỗi thời.

## Kiểm thử và provenance

- **Full suite: 255 ca — 248 PASS / 1 FAIL / 6 SKIP.** `ContentEditingTests.testInstalledVietnameseInputContext` vẫn trả `tieengs vieetj ` thay vì `tiếng việt `. Giữ nguyên FAIL; chưa xác minh Telex/VNI/IME toàn diện.
- **14 ca mới PASS:** 5 Core, 6 App model/pixel/persistence/export, 3 App hosted native interaction/layout. Các ca cũ chạy lại trong full suite.
- **Benchmark Release riêng: 6 PASS / 0 FAIL / 0 SKIP.** Sáu ca opt-in của full suite được chạy ở lượt riêng này. Probe chỉ ghi số đo, không có tiêu chí PASS cho 60 FPS.
- **Release cuối PASS**, arm64, minOS 14.0, codesign deep/strict ad-hoc PASS; 678 khóa VI/EN khớp, 547 tham chiếu resolve; project inventory PASS; 16 release-policy tests PASS.
- Máy kiểm: Apple M1 Pro, 32 GB, macOS 27.0.1, Xcode 27.0, Retina 2×. Chưa kiểm máy chuẩn M1/16 GB, macOS 14 hoặc non-Retina.
- Code+resource commit **`83bf7fb2fb83b1d759bda6b2d5cd68549e58e4ee`**, fingerprint **`5dc4bbf86c0da545049ab6d8a39d4ed524ac237558f0dac12468094343474971`**, Release UUID **`3BFD20CD-2FEF-365E-A95E-FDF6CB373AD3`**. QA có namespace riêng, gỡ association tài liệu và ký lại ad-hoc; UUID/PhotoAxisCore khớp Release. Release và bản giao có executable/Core SHA-256 giống nhau.
- Full suite chạy trước bản sửa chuỗi tooltip cuối; sau đó chỉ sửa tài nguyên localization, kiểm localization/project và build Release lại. Benchmark chạy trước việc đổi thứ tự hiển thị Levels; render/model không đổi sau benchmark. UUID và hash riêng của benchmark được giữ trong `benchmark-provenance.json`.
- `check.sh` dùng `set -e`, nên thất bại Telex làm mất dòng echo cuối; evidence locator được lấy từ `xcodebuild -resultBundlePath` để collect log. Không đổi kết quả `TEST FAILED` hay summary.
- Chưa chạy CI remote cho build 12; kết quả CI build 10 là lịch sử, không dùng để nhận PASS cho build 12.

## Đo hiệu năng

Cùng fixture 24 MP/10 layer, 5 lượt mỗi thao tác, 100 mẫu worker/thao tác:

| Worker p95 | Build 11 | Build 12 |
|---|---:|---:|
| Pan | 10,73 ms | 10,36 ms |
| Zoom | 10,91 ms | 10,16 ms |
| Slider | 8,80 ms | 9,00 ms |
| Góc Perspective | 15,57 ms | 17,26 ms |

Đây là thời gian worker, không là độ trễ chuột đến màn hình. Không nhận mọi thao tác nhanh hơn: góc Perspective tăng khoảng 10,9%; tải máy/phần mềm nền chưa được kiểm soát đủ để kết luận nguyên nhân.

Probe MTKView pan mô phỏng: **64 mẫu**, request→present p95 **55,70 ms**, FPS trong 5 khoảng kéo **3,83–37,78** (build 11 từng ghi 50,84–54,13). Phép đo lần này dao động rõ và không đủ để chứng nhận FPS liên tục hoặc kết luận tốc độ tương đương baseline. Cần phép đo có kiểm soát/chuột thật trên máy đích; PERF-03 tiếp tục mở. Không dùng PASS của bài thu thập benchmark để bỏ qua số đo này.

Recovery 5 tab hoàn tất 10,60 giây trong stress benchmark. Decoded cache về 0 sau các vòng đóng tab; vẫn còn pool Metal/RSS và cảnh báo `MDB_MAP_FULL`/QoS trong logs. Chưa nhận giảm RAM đỉnh hoặc không leak dài hạn.

## Kiểm trực tiếp và đầu ra độc lập

Desktop QA chỉ dùng fixture tổng hợp, bundle riêng; bản `/Applications/PhotoAxis.app` và tài liệu đang mở của người dùng được giữ nguyên.

- Native VI: Levels 18/1,4/255; preset Scan sáng; chọn ROI chữ nhật; Brush vượt mép ROI; Tẩy giữa; bỏ chọn; Undo/Redo; lưu .paxis; xuất PNG gốc và PNG in; hai bố cục. Release cuối khởi động lại, preset và bố cục còn; mở project giữ đúng hai lớp/Levels.
- Native EN Release cuối: mở cùng .paxis, xem hai lớp/Levels 18/1,4/255; chuyển Focused/Full; xác nhận tooltip mới. Số dùng dấu phẩy theo locale hệ điều hành.
- ZIP CRC PASS, schema 5, hai nét `brush`/`erase` giữ clip giống nhau; source nhúng SHA-256 khớp byte fixture gốc.
- ImageIO/CGContext độc lập: 2.790 pixel thay đổi trong nét vẽ, **0 pixel ngoài bounding ROI đổi**, vùng tẩy giữa giống composite trước khi vẽ, hai đoạn cọ hai bên vẫn còn. Output 640×480, DPIWidth/DPIHeight 300.
- Cua desktop không kiểm mọi trường hợp. Elip/Guides/copy-paste có bằng chứng test đã nêu; không thay thế bằng tuyên bố đã dùng toàn bộ trên desktop. OCR/Bảng ảnh/Làm mờ–che chỉ chạy regression suite trong build này, không lặp native end-to-end của build 11.

Ảnh kết quả: [VI Tập trung/Levels](bang-chung/BASIC-TOOLS-20261006/native-levels-focused-vi.png), [VI Brush/Tẩy](bang-chung/BASIC-TOOLS-20261006/native-paint-erase-vi.png), [EN Đầy đủ](bang-chung/BASIC-TOOLS-20261006/native-levels-full-en.png).

## Giao bản local

Thư mục `$BUILD_ROOT/Deliverables/2026-10-06-build12-basic-tools/` có PhotoAxis.app, DMG, source GPLv3 cùng commit, LICENSE/SOURCE, SHA256SUMS và receipt.

- DMG **`1eacd024408e6d01e8a880c61d324a67ccccc4b4f9565163aa3b9ce67289433c`**; packaging checkout sạch `83bf7fb`.
- Mount read-only, payload app/Applications shortcut/LICENSE/SOURCE, tree hash/chữ ký và detach PASS; copy bản giao khớp SHA-256.
- Đây là bản ad-hoc local, chưa Developer ID/notarization/Gatekeeper cài sạch. Không cập nhật website, không push nhánh hoặc phát hành stable trong lượt này. Source archive đi kèm để có mã tương ứng dù commit chưa lên remote.

## Giới hạn và public

Tẩy chỉ dùng Paint hiện/không khóa/chưa biến đổi/cùng canvas; không tẩy trực tiếp ảnh, text, shape hoặc Paint đã Move/Crop/Perspective/scale. Histogram là nguồn và độ sáng, không RGB hậu chỉnh. Vùng chọn hiện hành là state tạm của tab, không lưu/Undo riêng; clip từng nét thì được lưu. Căn chỉ một lớp. Masks/healing/Curves/lasso/magic wand/pressure chưa thuộc phần này.

`releaseReady=false`. Baseline 19/43 là build 3; nghiệm thu đầy đủ build 12, IME, máy đích/hiệu năng liên tục, runtime OCR/cold-warm, dữ liệu Scan thực/full batch, quota Paint/Sheet/Privacy, Developer ID/notary/cài sạch/offline vẫn chưa đóng. Không đổi trạng thái baseline vì các công cụ cơ bản đã build được.

[Bằng chứng](bang-chung/BASIC-TOOLS-20261006/README.md), [tiến độ](../TIEN_DO_TRIEN_KHAI.md).
