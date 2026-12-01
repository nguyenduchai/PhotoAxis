# ViePhoto 1.0.0 (32): bản phát hành đầu tiên trên GitHub Releases — 02/12/2026

- **Tải về:** `ViePhoto-1.0.0-32.dmg` trên [GitHub Releases](https://github.com/nguyenduchai/ViePhoto/releases), kèm tệp `.sha256`.
  - Bản ký ad-hoc, chưa notarize: lần đầu mở cần chọn **Vẫn mở** trong Cài đặt hệ thống › Quyền riêng tư & Bảo mật.
  - Yêu cầu Mac Apple Silicon, macOS 14 trở lên.
- **Thay đổi so với build 31:**
  - Build được với Xcode 16.4 (CI): hàm khởi tạo rõ ràng cho cache ảnh; API Liquid Glass chỉ biên dịch với SDK macOS 26; viết lại phép tính histogram. Không đổi hành vi trên macOS 26.
- **Dọn repo:**
  - Gỡ GitHub Pages, website và GitHub Actions; đổi tên repo thành `ViePhoto`.
  - Gỡ công cụ cổng phát hành cũ, thay bằng `scripts/make-dmg.sh` (đóng gói DMG có kiểm tra; ký Developer ID và notarize khi có chứng thư).
  - Gỡ thư mục bằng chứng 141 MB và các tài liệu hết hiệu lực.
  - README viết lại.

---

# ViePhoto 1.0.0 (31): gỡ tính năng ít dùng — 30/11/2026

Theo danh sách người dùng đã duyệt, đã gỡ hoàn toàn:

- Xử lý scan hàng loạt.
- Thiết lập chỉnh ảnh đã lưu và Sao chép/Dán chỉnh ảnh.
- Lấy mẫu giấy/vùng xám.
- Menu Văn bản.
- Mục "Khôi phục tài liệu…" luôn bị mờ.
- Trang Cài đặt › Hiệu năng (canvas luôn dùng chế độ Tự động).
- Nhận diện hồ sơ `.paxcase` cũ.
- Bán kính và Ngưỡng làm nét: chỉ còn Mức làm nét, bán kính cố định 1 px. Tệp cũ vẫn mở được.

Scan một trang, Mặt nạ lớp và các công cụ còn lại giữ nguyên.

**Kiểm tra và cài:**
- check.sh: Core 27/27; App 261 = 251 PASS / 10 SKIP / 0 FAIL; benchmark 6/6.
- Release 31 đã cài; chỉ còn `/Applications/ViePhoto.app`. `releaseReady=false`.

[Báo cáo](bao-cao/GO_TINH_NANG_IT_DUNG_2026-11-30.md) · Receipt cài 31.

---

# ViePhoto 1.0.0 (30): đổi tên, trang chủ mới, rà bố cục — 19–20/11/2026

- **Đổi tên PhotoAxis → ViePhoto toàn bộ:**
  - Bundle ID `local.viephoto.development`; project, scheme và module mới.
  - Định dạng dự án mới `.viephoto`; tệp `.paxis` cũ vẫn mở và lưu được.
  - Tự chuyển cài đặt và thư mục khôi phục từ PhotoAxis một lần.
  - Icon Liquid Glass vẽ bằng vector.
- **Trang chủ mới:** cột "Bắt đầu", Tạo nhanh, Gần đây (có ảnh thu nhỏ), Tiện ích.
- **Rà kích thước và khoảng cách:** test quét mới kiểm chữ bị cắt và control sát nhau ở VI/EN, 1100×700 và 1280×800, trên trang chủ, 6 công cụ, 4 trang bảng phải và Cài đặt. Lần đầu tìm 70 lỗi, nay còn 0. Các chỗ đã sửa:
  - Trang chủ co giãn theo bề rộng.
  - Nút Hoàn tác/Làm lại và Cài đặt/Phím tắt cách nhau 8 pt; nhóm zoom cách 4 pt; nút trang cách 4 pt.
  - Hàng nút lớp cách 6 pt; hàng lớp và hàng điều chỉnh thoáng hơn.
  - Gợi ý Cọ chỉ hiện khi cần chú ý.
  - Icon trong Cài đặt nằm thẳng một cột.
- **Tên tệp dài:**
  - Tab rút gọn ở giữa, giữ đuôi tệp, không còn chạy xuống dưới nút ×.
  - Viên tiêu đề cũng rút gọn ở giữa; tooltip hiện tên hoặc đường dẫn đầy đủ.
- **Sửa lỗi:** test chạy trong app không còn ghi vào kho khôi phục thật của người dùng.

**Kiểm tra và cài:**
- check.sh: Core 27/27; App 264 = 253 PASS / 11 SKIP / 0 FAIL; benchmark 6/6.
- Release 30 đã cài; chỉ còn `/Applications/ViePhoto.app`. `releaseReady=false`.

[Bố cục](bao-cao/BO_CUC_KICH_THUOC_2026-11-20.md) · [Đổi tên](bao-cao/DOI_TEN_VIEPHOTO_2026-11-20.md) · [Trang chủ](bao-cao/TRANG_CHU_2026-11-19.md) · Receipt cài 30.

---

# PhotoAxis 1.0.0 (26) — Liquid Glass native, 19/11/2026

Giao diện chuyển sang Liquid Glass theo mockup đã duyệt. Canvas tràn hết cửa sổ dưới titlebar trong suốt; thanh trên chia thành các viên kính (tên tệp + trạng thái · tùy chọn công cụ căn giữa · Hoàn tác/Làm lại · Xuất nhanh nhuộm màu nhấn). Rail công cụ 58 pt nút tròn; tab dạng viên; bảng phải nổi mặc định 360 pt; thanh trạng thái viên kính với −/+ và Vừa màn hình; thước là dải kính. "Vừa màn hình" và căn giữa dùng vùng không bị kính che. Chế độ tối: biểu tượng đang chọn sáng hơn, tab giữ chữ dễ đọc. macOS 26+ dùng kính hệ thống, macOS 14–25 dùng vật liệu mờ cùng bố cục. check.sh 257 = 246 PASS / 11 SKIP / 0 FAIL, Core 34/34, 0 cảnh báo constraint; benchmark 6/6. Release 26 đã cài, chỉ còn một app. Chưa commit; `releaseReady=false`. [Báo cáo](bao-cao/LIQUID_GLASS_2026-11-19.md) · Receipt cài 26.

---

# PhotoAxis 1.0.0 (25) — Bảng ảnh, 19/11/2026

Ảnh trên trang Bảng ảnh/PDF tựa vào đáy ô, nằm ngay trên chú thích của nó, thay vì căn giữa và để một khoảng trống lớn; các chú thích cùng hàng thẳng một dòng. Danh sách ảnh hiện 2 dòng căn giữa: tên tệp và chú thích (hoặc kích thước px). Đã kiểm với ảnh và PDF thật, panel 300/420 pt, sáng/tối, VI/EN. check.sh: Core 25/25, App 256 = 246 PASS / 10 SKIP / 0 FAIL; benchmark 6/6. Release 25 đã cài và mở từ Applications, chỉ còn một app. Chưa commit; `releaseReady=false`. [Báo cáo mục 13](bao-cao/DANH_GIA_GIAO_DIEN_THUAT_TOAN_2026-11-12.md) · Receipt cài 25.

---

# PhotoAxis 1.0.0 (24) — đánh giá giao diện và thuật toán, 12–19/11/2026

Hiệu năng (Release): nét cọ đang vẽ 4.838 → ≈ 10 ms nhờ cache nét tăng dần; 300 nét ấm 354 → ≈ 24 ms và pan 382 → ≈ 11 ms nhờ bake lớp vẽ (half-float tuyến tính, theo vùng nhìn thấy khi zoom lớn); Curves ở 100 % 1.674 → ≈ 20–27 ms; thumbnail 44 → 17–23 ms. Độ trễ sự kiện nhập → khung trên app thật: trung vị 37,1 ms, p95 45,7 ms, ≈ 60 fps. Giao diện: panel phải Thuộc tính trên/Lớp–Lịch sử dưới với thanh chia, chiều cao danh sách theo số hàng; màu tách ra popover; nút chọn có tô màu nhấn; theme và nền canvas tự theo hệ thống; Điều chỉnh chia 4 nhóm thu gọn; histogram trong Curves; tiện ích có nút chính rõ, chỉ hiện điều khiển áp dụng được và hàng nút tự xếp dọc khi hẹp; Xuất thêm HEIC và ước tính dung lượng; In cảnh báo PPI thấp. OCR đọc theo hàng có dung sai. Gỡ mô-đun Điều tra; `.paxis` v2 có liên kết hồ sơ vẫn mở được và lưu lại thành v1.

check.sh: Core 25/25, App 255 ca = 245 PASS / 10 SKIP / 0 FAIL, 0 cảnh báo constraint; benchmark 6/6. Release 24 đã cài và mở từ Applications; backup tạm build 23 và bản trùng đã dọn theo quy tắc một app. Ad-hoc local, chưa commit; `releaseReady=false`, chưa DMG24/push/deploy. [Báo cáo](bao-cao/DANH_GIA_GIAO_DIEN_THUAT_TOAN_2026-11-12.md) · Receipt cài 24.

---

# PhotoAxis 1.0.0 (23) — tối ưu Mở tệp

Kiểm/cài 12/10/2026; đối chiếu và chốt 14/10/2026. Mở `.paxis` tái sử dụng schema đã kiểm thay vì giải mã JSON hai lần; nguồn ảnh hash một lần và dùng lại bitmap đã xác minh nếu cùng bytes còn trong cache. Giảm cập nhật workspace; trạng thái Saved đúng ngay lần hiển thị đầu. Giữ type/EXIF/P3/alpha/quota/CRC/SHA/cancellation/nguồn nhúng và Save đúng định dạng. Sửa thêm cache provenance, ca hồi quy FAIL-before/PASS-after đã lưu.

Năm lượt Release: JPEG/PNG 24 MP qua bitmap worker giảm 3,7%/6,7%; project131.072 điểm reader giảm 51,2%; cache ấm nhập lại cùng nội dung giảm 93–94%. Tab-ready JPEG gần như không đổi; chưa chứng nhận cold-open/desktop presentation. Full Debug 332 PASS / 0 FAIL / 9 SKIP +hai Release PASS → unique 334 PASS / 0 FAIL / 7 SKIP trên341 ca.18 tooling/native theo scope PASS. Release 23 đã cài Applications, backup22/interim23 giữ riêng; Settings23/VI/Theo hệ thống/cm verified12/10, payload khớp khi đối chiếu14/10. `releaseReady=false`; chưa DMG23/push/deploy. [Báo cáo](bao-cao/TOI_UU_MO_TEP_2026-10-12.md).

---

# PhotoAxis 1.0.0 (22) — Lưu đúng định dạng, kiểm11/10, chốt12/10/2026

Lưu/⌘S ghi lại PNG/JPEG/HEIC/HEIF/.paxis đang mở; Lưu thành chọn định dạng và giữ đích mới cho lần lưu tiếp theo. PNG giữ alpha, JPEG nền trắng, HEIC dùng ImageIO; .paxis giữ lớp và nguồn nhúng. Tệp sạch không mã hóa lại; ghi an toàn và chặn đích chỉ đọc, bị thay đổi bên ngoài hoặc thuộc tab khác. Sửa tiêu đề cửa sổ sau Save As.

334 ca Debug: **326 PASS / 0 FAIL / 8 SKIP**; chín ca mới, sáu persistence và18 tooling PASS. Native tiếng Việt/đầu ra đã xác minh. Tám SKIP gồm sáu benchmark và hai Telex unavailable; FAIL Telex21 chưa giải quyết. Release22 đã cài và mở từ Applications sau khi process cũ ngừng; backup21 giữ riêng, không can thiệp tài liệu/recovery/preferences. Chưa stable public/notarized/DMG22/CI remote/deploy, `releaseReady=false`. [Hướng dẫn](HUONG_DAN_LUU_DUNG_DINH_DANG.md), [báo cáo](bao-cao/LUU_DUNG_DINH_DANG_2026-10-11.md).

---

# PhotoAxis 1.0.0 (21) — sửa vùng chọn, 11/10/2026

Esc hủy vùng chọn đang nhập giữ vùng đã chốt trước đó; ⌘D dừng tracking để thả chuột muộn không chọn lại. Thêm hai ca hồi quy; scope tính năng/schema không đổi. 325 ca unique324 PASS/1knownsyntheticTelexFAIL/0 SKIP sau6Releasebenchmarks;18toolingPASS. Một Visionfixture thật có provenancePASS, native VI/EN/outputaudit theo scope. Release21 đã cài Applications, backup20giữ riêng. Chưa stablepublic/notarized/DMG21/CIremote/deploy; `releaseReady=false`. [Báo cáo và giới hạn](bao-cao/KIEM_THU_TOAN_UNG_DUNG_2026-10-11.md).

---

# PhotoAxis 1.0.0 (12) — công cụ cơ bản, 06/10/2026

Thêm Tẩy trên Paint (E), Levels/histogram nguồn, Smart Guides/căn theo canvas, sao chép và preset chỉnh ảnh, ba preset xuất nhanh, vùng chọn chữ nhật/elip (M/Shift+M). Vùng chọn giới hạn Brush/Clone/Tẩy; clip được lưu trong từng nét. Eyedropper có mẫu 1/3/5 px và 8 màu gần đây. Bố cục Tập trung mặc định dành chung vùng panel cho Thuộc tính/Lớp/Lịch sử; Đầy đủ hiện Inspector và Lớp cùng lúc. Tối/Sáng/Theo hệ thống được giữ.

Dự án dùng tính năng mới cần schema 5/build 12; đọc dự án cũ 1–4. Tẩy chỉ Paint hiện/không khóa/chưa biến đổi/cùng canvas. Full suite 248 PASS/1 FAIL Telex/6 SKIP, 14 ca mới và 6 benchmark riêng PASS. VI/EN scoped native QA, audit pixel/source và DMG ad-hoc local hoàn tất. Chưa chạy remote CI/publish build 12; chưa notarized stable. [Hướng dẫn](HUONG_DAN_CONG_CU_CO_BAN.md), [báo cáo và giới hạn](bao-cao/CONG_CU_CO_BAN_2026-10-06.md).

Build12 adds Paint Eraser, live Levels/source-brightness histogram, canvas guides/alignment, adjustment presets/copy, quick export, rectangular/elliptical stroke clipping, average Eyedropper/recent colors and a native Focused/Full layout. Schema5 is required for new features; older projects remain readable. Local verification and delivery are scoped above; public signing/target qualification remain open.

---

# PhotoAxis1.0.0(10) — tiện ích tài liệu và bảo mật, 05/10/2026

Theo yêu cầu chủdựán đã bỏ mọi chức năng điều tra ngoài OCRtiếngViệt và Bảngảnh khỏigiao diện. OCRdùngcanvasđãchốthoặcROI,cóeditabletext/copy/TXT/cancel. Bảngảnhthiếtkếlạivớiaddcurrent/multifile/reorder/caption/title/note/1-2-4-6A4/orientation/livepreview/PDFallpages/PNGcurrent300PPI. Thêmcoverblack/blur/pixelation vớiROI/strengthlivepreview/optionalofflinefacegợiý;Applythànhlockedordinarylayers,mộtUndo. `.paxis`giữnguồn;shareflattenedimages/PDF. Legacycasearchivegiữnguyên,managedprojectopensordinaryunsavedcopy;writeintoarchiveblocked.

Local227total223PASS/1knownTelexFAIL/3SKIP;17newPASS,Releasead-hocPASS. NativeVIprivacy/modes/Apply/Undo/Redo/Save scoped; exportpipelineđọcprojectnativevàindependentpixel/PDFauditPASS. NativeOCR/Sheet/Export/ENreopenincompleteafterMaclock. Stableinstaller/signing/target/fullacceptancequalificationremainopen. [Guide](HUONG_DAN_OCR_BANG_ANH_BAO_MAT.md), [evidence](bao-cao/TIEN_ICH_BAO_MAT_2026-10-05.md).

The current UI retains Vietnamese OCR and photo sheets, removing the former case, video, measurement, audit and comparison workflows. Privacy regions preview black cover, Gaussian blur or pixelation, then commit ordinary locked layers in one Undo step. Photo sheets add the open canvas or files, reorder and caption photos, preview A4 layouts and export all-page raster PDF or current-page PNG at300PPI. Editable projects retain original source bytes. Old archives remain intact; bound projects open as unsaved ordinary copies. Scoped local verification is recorded above; no public notarized stable installer is claimed.

---

# Cài đặt và khả năng hủy OCR — build9, 04/10/2026

PhotoAxis **1.0.0(9)** thiết kế lại Cài đặt native theo danh mục bên trái và nhóm điều khiển bên phải: Chung/Giao diện/Workspace/Canvas/Cọ mặc định/Lưu và xuất tệp. Có **Tối/Sáng/Theo hệ thống**, áp dụng ngay và giữ qua mở lại. Thêm bật/tắt vòng cọ, recovery10/30/60giây, định dạngPNG/JPEG mặc định, chất lượngJPEG1–100 và giữ tỉ lệ xuất. Tự lưu lựa chọn hợp lệ/reset riêng nhóm; ngôn ngữ áp sau khởi động lại.

Phân tích trên ảnh đang mở có **Hủy nhận dạng chữ** khi Vision chạy, trả lại workspace và bỏ kết quả muộn/không ghi OCRchưa hoàn tất. macOSworker chưa dừng sẽ chặn OCRmới, vẫn cho chỉnh sửa. Sửa lỗi qualityJPEGsai chặn lưu tùy chọn độc lập. Schema project/case giữ4/2; readerproject1–4.

Preferences now has six native category pages, Dark/Light/Use System with immediate appearance changes and persistence, brush outline visibility, recovery interval and export defaults. Cancel text recognition restores the workspace and discards unfinished or late OCR results. Valid independent file preferences still save when JPEG quality is invalid. This is a local ad-hoc development build; full target, IME, performance and signed installer acceptance remains open.

[Hướng dẫn Cài đặt](HUONG_DAN_CAI_DAT.md), [báo cáo kiểm](bao-cao/CAI_DAT_KIEM_THU_2026-10-04.md). Fullsuite206PASS/1knownTelexFAIL/3SKIP; CI205PASS/0FAIL/5SKIP; benchmark3PASS riêng, Perspectiveperformance vẫn mở. `releaseReady=false`, chưa installerpublicnotarized.

---

# Phân tích ảnh đang mở và con trỏ công cụ — build8, 04/10/2026

PhotoAxis **1.0.0 (8)** dùng tab đang hoạt động cho Phân tích/Đầu ra. Ảnh thường dùng ngay OCR, chú thích, đối chiếu, đo có hiệu chuẩn, che vùng và xuất bản chia sẻ. Phiên tạm có thể lưu thành `.paxcase`, ghi rõ bản PNG dựng từ canvas và hash nguồn/model; giữ nguyên tài liệu `.paxis` và Undo. Tab hồ sơ tiếp nhận giữ immutable originals và audit như trước. Model/tab đổi ngăn dùng kết quả hoặc draft cũ.

Con trỏ native theo từng công cụ, tay nắm resize/xoay, Hand mở/nắm, Zoom ± theo Option và Clone lấy mẫu theo Option. Space tạm pan rồi khôi phục. Có vòng cọ như trước; ROI/đo/che và đối chiếu dùng cursor phù hợp.

Hướng dẫn, [báo cáo](bao-cao/OPEN_IMAGE_CURSOR_2026-10-04.md). Phiên dựng từ canvas không thay file gốc tiếp nhận; lưu hồ sơ phân tích để giữ kết quả. `releaseReady=false`; nghiệm thu đầy đủ, IME/máy đích/hiệu năng/DeveloperID/notary/cài sạch vẫn mở. Định dạng project/case giữ nguyên.

Open-image analysis uses the active tab, including committed edits. Ordinary documents can use OCR, annotations, before/after review, calibrated measurement and reviewed sharing exports immediately. Save the derived canvas analysis as a case to retain its results; editable documents stay intact. Received-original cases retain their existing intake/audit semantics. Native tool cursors follow tools, handles, Option and Space. This development build is not a signed/notarized public installer.

---

# Thước, Cài đặt và công cụ hồ sơ — build7, 03/10/2026

- Thiết kế lại thước ngang/dọc: số dọc nằm ngang, nhãn chỉ hiện khi đủ chỗ, tọa độ khớp canvas; thêm đơn vị px/mm/cm/in theo PPI.
- Cài đặt bốn nhóm Chung/Workspace/Canvas/Cọ mặc định; tùy chọn có lưu, reset từng nhóm, cuộn và resize. Nền/ô trong suốt cập nhật trực tiếp; cọ mặc định áp cho tài liệu mở mới.
- Bốn nút Chỉnh sửa/Nguồn/Phân tích/Đầu ra luôn thấy trong bảng phải. Công cụ điều tra dùng canvas/workspace chung; không có menu/form điều tra riêng.

[Hướng dẫn Cài đặt](HUONG_DAN_CAI_DAT.md), quy trình điều tra, [bằng chứng](bao-cao/WORKSPACE_UI_2026-10-03.md). Bản phát triển ad-hoc; `releaseReady=false`, chưa phải installer notarized. Schema project/case giữ nguyên4/2.

# PhotoAxis1.0.0(6) — Paint1 và xem trực tiếp

- Brush B: nét theo màu tiền cảnh, cỡ/hardness/opacity, nội suy, layer paint editable; mouseUp một Undo, Escape hủy nét.
- Clone Stamp S: Option-click hoặc click→Option-Return lấy composite cố định; aligned/unaligned, nguồn sRGB/SHA256 nhúng trong schema4.
- Scan không cần nút Preview; Crop/Perspective tự hiện inset; Image Size/Canvas Size tự preview khi nhập/đổi neo. Apply chốt Undo; Cancel giữ original.
- Save/Open/Export/recovery và case audit tiếp nhận paint; derived case giữ mẫu chưa Save, không ghi đè intake.
- Development build local, chưa stable public/DeveloperID/notary; không pressure/tablet/eraser/healing/texture/mask. [Hướng dẫn](HUONG_DAN_BRUSH_CLONE.md), phạm vi.

# PhotoAxis 1.0.0 (5) — workspace tích hợp, bản phát triển

Đã hợp nhất chức năng điều tra vào workspace chỉnh sửa: Nguồn/Phân tích/Đầu ra trong bảng bên phải, mở hồ sơ qua Tệp → Mở, ảnh thành tab và danh mục đồng bộ hồ sơ. Bỏ menu và cửa sổ Điều tra riêng; tham số inline, chọn ROI/điểm trực tiếp trên canvas, đối chiếu/OCR review trong cùng cửa sổ. Draft đổi tab/model hủy an toàn; bảo vệ tab orphan chưa lưu. Full168ca164PASS/1knownTelexFAIL/3benchmarkSKIP,9ca mớiPASS; Release/native VI/EN scoped và16policyPASS. Hướng dẫn, [báo cáo/bằng chứng](bao-cao/HOP_NHAT_WORKSPACE_2026-10-03.md).

Investigation tools now share the native editing workspace. Sources, Analysis and Output live in the sidebar; cases open through File → Open and working images use document tabs. Separate Investigation menus, windows and modal parameter forms are removed. Pick image regions and points on the canvas; compare and review OCR in the same window. Draft cancellation protects changed contexts and unsaved orphan tabs. Local168tests:164PASS/1knownTelexFAIL/3benchmarkSKIP, including9newpassingtests. Native cold OCR and supported-target/full acceptance remain unqualified; no signed/notarized stable installer yet.

---

# PhotoAxis1.0.0(4) — Scan1, bản phát triển

Scan1 thêm nhận diện trang/căn góc chữ, làm sạch nền/đen trắng thích nghi, nắn bow hai trục thủ công, chuẩn hóa A4/Letter/pixel/PPI và batch1–50ảnh xuất PNG/project/PDF/manifest. Giữ nguồn và typed layers, một Apply một Undo; file có Scan dùngschema3, reader mới vẫn đọc1/2. Fullsuite155PASS/1knownTelexFAIL/3SKIP;11Scan testsPASS, Release/ad-hoc PASS. [Hướng dẫn](HUONG_DAN_SCAN.md), [bằng chứng và giới hạn](bao-cao/SCAN_2026-10-03.md).

Scan1 adds page/text-angle detection, paper cleanup and adaptive black/white, manual two-axis bow correction, standard page sizes/PPI and serial batch PNG/editable-project/PDF/hash-manifest output for up to50images. Source bytes remain embedded; Scan projects require schema3, with backward reading of1/2. Real camera/book/fullquota and supported-target qualification are pending. Local155PASS/1knownTelexFAIL/3SKIP;11newScan testsPASS. No signed/notarized stable installer yet.

---

# PhotoAxis 1.0.0 (3) — release notes chuẩn bị, chưa public

Nghiệm thu local03/10/2026 bổ sung New presets/5tab isolation/History–saved markers nativeVI/EN trên build3:19/43caPASS. Phím Telex VI nhập hai dòng/commit/cancel có bằng chứng,EN source/VNI còn thiếu. Benchmark riêng3PASS nhưngcorner chỉ31% mẫu worker≤33,333ms; chưa chứng nhận nativeFPS/máy đích. Không sửa mã sản phẩm hoặc đổi trạng thái public. [Báo cáo](bao-cao/P12-native2.md).

Local verification on 3October2026 closes New presets, five-tab isolation and History/saved markers in native VI/EN:19of43acceptance cases pass. Real VI Telex key conversion/multiline/commit/cancel is recorded;EN input context/VNI remain unverified. A separate benchmark passes3tests, but only31% of perspective corner worker samples are within33.333ms; nativeFPS/target hardware remain unqualified. Product code and public status are unchanged.

## Investigation 1 — phần mở rộng local

Gói phục vụ điều tra đã có hồ sơ `.paxcase`, file tiếp nhận đúng byte/SHA-256/metadata, thông tin bàn giao và nhật ký xử lý bền vững độc lập Undo; danh mục ảnh, chú thích typed và ô phóng to, so sánh nguồn/kết quả đồng bộ zoom/pan/swipe. Working archive điều tra dùng `.paxis` schema2; tài liệu thường giữ schema1. Export PNG/PDF A4 1/2/4ảnh/trang yêu cầu rà soát vùng che theo model hiện tại; file chia sẻ flatten, không nhúng nguồn. Có xuất danh mục/full log JSON.

## Investigation 2 — OCR/video/đo, build3 lịch sử

Build3 thêm OCR tiếng Việt native Vision trên ROI nguồn tiếp nhận; giữ bản máy read-only và các xác nhận người dùng riêng, engine/OS/hash/log. Giữ videoMOV/MP4/M4V nguyên byte và trích frame từ sample hình thực với ordinal/PTS hữu tỷ/track/transform/hash; offset thời gian tương đối cần căn cứ và không thayPTSgốc. Đo đoạn/diện tích cần thước chuẩn/đơn vị/căn cứ hình học, lưu điểm/modelhash và từ chối calibration cũ khi model đổi. JSON phân tích snapshot riêng có receipt/hash chứa dữ liệu chưa che. Case1 đọc tương thích, thêm analysis chuyển case2; `.paxis` thường1/working2 giữ nguyên.

144PASS/0FAIL/4SKIP, Release/ad-hoc/localDMG3PASS; native VI/EN có phạm vi ghi rõ. OCR theo khả dụng `vi-*` runtime; không fallback tiếng Anh hoặc dựng chữ. Video một track/512MiB/120sdecode, PNG SDR8bit dẫn xuất, chưa timeline/player. Đo một tỷ lệ đồng nhất, không tự kiểm camera/mặt phẳng/lens/depth/độ không đảm bảo. Chưa batchOCR/search/clickpoints/PDFautoOCR–measuretable, chữ ký số/timestamp độc lập/mã hóa/kho tập trung. SHA-256 không xác thực nguồn gốc/thời gian hoặc thay hồ sơ bảo quản. Hướng dẫn, bằng chứng/giới hạn, [public](bao-cao/TONG_TIEN_DO_VA_PUBLIC_2026-10-02.md).

Investigation1 provides exact original bytes, intake/raw metadata, durable audit history, case catalogs, typed annotations/magnifiers, synchronized comparison and reviewed flattened PNG/A4 PDF sharing. Investigation2 adds runtime-available native Vietnamese OCR with separate raw text and explicit human confirmations, preserved original video and decoded frame ordinal/exact rational PTS with justified relative offsets, and calibrated distance/area tied to source/model hashes. Analysis JSON is an unredacted snapshot with audit/output receipts. Case1 remains readable; adding analysis upgrades to case2. Ordinary project1/bound working project2 remain unchanged.

Local build3 has144passing tests/0failures/4skips, scoped native VI/EN verification and an ad-hoc local DMG. No public notarized installer or supported-target/full-quota qualification yet. Vietnamese OCR availability varies by OS; no English substitution. Video output is derived SDR8-bit, one video track with documented limits. Measurements require independently suitable geometry/scale; no automatic camera/lens/depth or uncertainty assessment. Signatures/trusted timestamps/encryption/central storage and timeline/batchOCR/canvas point picking/PDF analysis tables remain outside current implementation. Hashes do not authenticate origin/time or replace custody procedures.

## Tiếng Việt

PhotoAxis là trình chỉnh ảnh native trên macOS, có workspace Tiếng Việt/English, layer ảnh/chữ/hình và Perspective Crop toàn tài liệu giữ editable. Luồng đã triển khai gồm nhập PNG/JPEG/HEIC, nhiều tab, Move/Transform/History, Crop/kích thước/xoay/lật, chữ/hình/màu/Eyedropper và điều chỉnh ảnh theo layer.

Save `.paxis` schema1 giữ nguồn nguyên byte và layer/ma trận/clip/thông số trong một ZIP tự chứa. Export PNG/JPEG tạo ảnh phẳng sRGB8-bit với alpha hoặc matte, quality/kích thước/PPI và loại metadata GPS nguồn; export không xóa dirty marker. Recovery lưu thay đổi đã chốt; phiên chưa Apply không được hứa phục hồi. History không lưu qua lần mở lại; font không nhúng và thiếu font có thể thay hình thức chữ.

Mục tiêu Apple Silicon/macOS14+, tối đa8000px/cạnh,40MP canvas/mỗi nguồn,50layer,120MP nguồn duy nhất/tài liệu,5tab,100 bước/128MiB History. App offline, không tài khoản/cloud/telemetry/AI/subscription/updater. Không PSD/RAW/Mask/Intel/App Store.

**Trạng thái chuẩn bị:** chưa có bộ cài public. Còn nghiệm thu Telex/VNI thực, native shortcut/bố cục/tác vụ nền tổng thể, macOS14/non-Retina/máy chuẩn, warning Metal/QoS, ký/notarize/cài sạch/offline. Publisher/support/license/giá/targetrepo/website chưa chốt. Bản ghi chú này phải được đối chiếu với manifest và phạm vi nghiệm thu cuối trước publish; không xóa các hạn chế khi chưa xử lý hoặc được chấp thuận rõ.

## English

PhotoAxis is a native macOS image editor with Vietnamese/English UI, typed image/text/shape layers, and document-wide editable Perspective Crop. Implemented workflows include PNG/JPEG/HEIC import, tabs, Move/Transform/History, crop/size/rotate/flip, text/shapes/color/Eyedropper and per-image adjustments.

Save `.paxis` schema1 preserves original embedded sources and layer/matrix/clip/parameters in one self-contained ZIP. Export creates 8-bit sRGB PNG/JPEG with alpha or matte, quality/size/PPI and fresh metadata without original GPS. Export leaves the project dirty marker intact. Recovery stores committed edits, not uncommitted tool drafts. History is session-only; fonts are not embedded and fallback can alter text appearance.

Target Apple Silicon/macOS14+,8000px/edge,40MP canvas/source,50layers,120MP unique sources/document,5tabs,100steps/128MiB History. Offline, without accounts/cloud/telemetry/AI/subscription/automatic updater. No PSD/RAW/Mask/Intel/App Store.

**Preparation status:** no public installer. Real Telex/VNI, remaining native shortcut/layout/background-task checks, macOS14/non-Retina/reference hardware, Metal/QoS evaluation and signed/notarized clean/offline installation remain pending. Publisher/support/license/pricing/repository/website targets are unconfirmed. Review against the final manifest and accepted scope before publication; do not erase unresolved limitations.
