# Đánh giá toàn bộ giao diện và thuật toán — 12/11/2026

**Phạm vi đã kiểm**

- **Mã nguồn:** nhánh `codex/full-app-qa`, commit `544f367`, khoảng 930 KB Swift.
- **Bản cài:** `/Applications/PhotoAxis.app` 1.0.0 (23).
- **Máy:** Apple M1 Pro, 32 GB, macOS 27.2.1.
- **Giao diện đã xem trực tiếp (ảnh 01–12):**
  - Màn hình chào.
  - Chỉnh sửa: các tab Thuộc tính, Lớp, Lịch sử.
  - Bốn tiện ích: OCR, Bảng ảnh, Làm mờ/che, Ảnh thẻ.
  - Hộp thoại Xuất và In (mở rồi bấm Hủy).
  - Cài đặt: các trang Giao diện, Không gian, Hiệu năng.
  - Chế độ tối: bật "Tối" trong Cài đặt để chụp, sau đó **trả lại "Theo hệ thống"** như trạng thái gốc.
- **Kèm theo:** tính tương phản từ token màu trong `WorkspaceStyle`.
- **Hiệu năng:** đo bằng một test Release đặt trên **bản chép trong thư mục tạm**, repo không đổi. Test này dùng lại `Perspective.metallib` của bản cài 23, vì máy chưa cài Metal Toolchain; kernel không đổi kể từ 03/10. Mã test, JSON và ảnh chụp nằm ở [bang-chung/DANH-GIA-20261112](bang-chung/DANH-GIA-20261112).

Không sửa mã sản phẩm, không lưu tài liệu. Tùy chọn giao diện chỉ được đổi tạm để chụp, rồi đã trả về như cũ. Ảnh mẫu mở trong app là bản chép đặt ở thư mục tạm.

## 1. Số đo

Điều kiện đo: Release, ảnh JPEG tổng hợp 6000×4000, viewport 1000×680 pt @2x. Thời gian tính từ lúc yêu cầu đến khi worker có bitmap xong, chưa gồm bước trình chiếu lên màn hình. Số liệu đầy đủ ở [do-hieu-nang.json](bang-chung/DANH-GIA-20261112/do-hieu-nang.json).

| Ca đo | Kết quả | Nhận xét |
|---|---|---|
| **M1.** Render tương tác khi nét cọ đang dài ra | 50 điểm: **40 ms**; 200 điểm: **90 ms**; 600 điểm: **1 636 ms**; 1 200 điểm: **4 838 ms** | Tăng nhanh hơn tuyến tính, vì mỗi điểm mới vẽ lại cả nét. Từ khoảng 200 điểm, khung hình đã quá 60 ms. |
| **M1b.** `extendPaint` kèm làm mới toàn workspace / không làm mới | **1,2–1,7 ms** / **0,1 ms** | Làm mới UI đắt gấp khoảng 15 lần thao tác model, nhưng giá trị tuyệt đối nhỏ, chưa phải nghẽn chính. |
| **M2.** Render đầy đủ: 1 lớp paint 300 nét so với chỉ có ảnh | Lần đầu **11 559 ms**; cache ấm **354 ms**; chỉ ảnh **20 ms** | Lớp paint nhiều nét làm mọi khung hình chậm khoảng 18 lần, kể cả khi cache mask đã ấm. |
| **M3.** Pan, sampling 0,5 | Có 300 nét: **382 ms/khung** (tối đa 523); chỉ ảnh: **5,2 ms**; texture Retina chỉ ảnh: **20 ms** | Pan với ảnh thường đã nhanh. Pan chậm hẳn khi có lớp đắt, vì mỗi khung đánh giá lại cả graph. |
| **M4.** Thumbnail lớp ảnh có điều chỉnh | Hiện tại **44 ms**; đề xuất (giải mã nhỏ trước) **25 ms** | Nhanh hơn khoảng 1,8 lần. Ưu tiên thấp. |
| **M5.** Scan ở zoom 100 % | Không scan **22 ms**; scan phẳng **24 ms**; scan có chỉnh cong **1 674 ms**; scan phẳng ở mức "vừa màn hình" **79 ms** | Phần chỉnh cong đắt gấp khoảng 70 lần, vì ROI là cả trang. Gaussian nền ít ảnh hưởng ở 100 %. |
| **M6.** So sánh `==` model 300 nét (`RenderKey`) | **8,5 µs** | Không đáng kể. Hạ ưu tiên mục này so với bản nháp trước. |

## 2. Thuật toán và hiệu năng, xếp theo số đo

| # | Mức | Vấn đề | Vị trí | Đề xuất |
|---|---|---|---|---|
| A1 | **P0 (M1)** | **Nét cọ đang vẽ được rasterize lại từ đầu ở mỗi điểm.** `PaintMaskKey` chứa cả `PaintStroke`, nên cache luôn miss. | `Commands/PaintEditing.swift:54`, `Renderer/PaintRasterizer.swift:27-37` | Giữ một bitmap mask cho phiên vẽ. Mỗi điểm mới chỉ vẽ thêm các dab từ điểm trước. Khi commit, cache theo `(layerID, strokeIndex)`. Mục tiêu: dưới 16 ms ở mọi độ dài nét. |
| A2 | **P0 (M2, M3)** | **Lớp paint là chuỗi node Core Image tăng theo số nét** (3–4 filter mỗi nét, nét tẩy bọc lại toàn bộ output). Graph này được đánh giá lại mỗi khung. | `PaintRasterizer.swift:21-80` | "Nướng" các nét đã commit thành raster theo tile cho mỗi lớp. Khi thêm nét, chỉ vẽ phần mới. Preview chỉ còn 1 node ảnh cộng nét đang vẽ. |
| A3 | **P0 (M5)** | **ROI của kernel cong trang bằng cả ảnh** (`{ _, _ in extent }`), nên viewport nhỏ cũng phải tính toàn trang. ROI của kernel perspective cũng là toàn bộ nguồn. | `ScanFilters.swift:30`, `ImagePipeline.swift:501` | ROI cong = `rect.insetBy(-0.12·w·|curveX|, -0.12·h·|curveY|) ∩ extent`. ROI perspective = bao của 4 góc `rect` qua ma trận ngược. |
| A4 | P1 (M3) | **Pan/zoom đánh giá lại cả graph tài liệu.** Ảnh thường không sao, nhưng có lớp đắt thì mỗi khung mất hàng trăm ms. | `DocumentCanvasView.swift:345-372` | Cache ảnh tổng hợp theo mức zoom (hoặc tile). Khi pan, chỉ dịch texture có sẵn và vẽ phần mép mới lộ ra. Graph đầy đủ chỉ chạy khi model đổi. |
| A5 | P1 | Mỗi khung cấp phát một `MTLTexture` mới cỡ viewport, rồi thêm một pass CI để scale vào drawable. Texture Retina mất 20 ms so với 5 ms của bitmap ½. | `ImagePipeline.swift:347-350`, `DocumentCanvasView.swift:36` | Dùng pool 2–3 texture. Render thẳng vào `drawable.texture` khi kích thước khớp. |
| A6 | P1 | **Mỗi `changed?()` làm mới toàn workspace** (M1b: 1,5 ms so với 0,1 ms). Chưa phải nghẽn, nhưng tăng theo số lớp và lịch sử. | `AppDelegate.swift:77`, `WorkspaceWindowController.swift:146` | Tách thông báo theo loại (canvas, lớp, lịch sử, công cụ) và gộp mỗi khung. Khi đang kéo, chỉ gửi loại canvas. |
| A7 | P1 | **OCR luôn ép mọi stage chạy trên CPU**, để tránh Neural Engine bị treo, nên chậm hơn mức cần thiết. `usesLanguageCorrection = false` dễ sai dấu (lỗi HÒ/HỒ đã ghi nhận). **Thứ tự dòng** sắp theo `y` tuyệt đối: hai dòng chỉ lệch 1 px trên cùng hàng sẽ đảo trái/phải, và văn bản nhiều cột bị trộn. | `InvestigationAnalysisEngine.swift:29-61` | Chạy mặc định, chỉ chuyển sang CPU khi quá thời gian chờ. Thử bật language correction kèm `customWords`, đo trên bộ scan thực. Gom dòng theo vùng chồng lấn dọc (≥ 50 % chiều cao), rồi sắp theo x; tách cột theo khoảng trống ngang. |
| A8 | P1 | **PDF Bảng ảnh rasterize cả trang ở 300 DPI** (A4 khoảng 2480×3508, 35 MB RGBA mỗi trang) rồi nhúng thành ảnh: chữ không chọn/tìm được, tệp lớn, chữ mờ khi phóng to. | `PhotoSheetEngine.swift:111-124` | Vẽ trực tiếp vào `CGContext` PDF: chữ dạng vector qua CoreText, ảnh ở độ phân giải gốc, giới hạn khoảng 300 DPI hiệu dụng. |
| A9 | P2 | Ảnh thẻ chạy phân tách nền Vision hai lần (preview ≤ 1024 px và full). Chuyển mask sang byte và ghép ảnh bằng vòng lặp Swift trên từng pixel full-res. | `IDPhotoEngine.swift` | Upsample mask preview kèm refine viền (guided filter), hoặc chạy Vision một lần ở ≤ 2048 px. Ghép bằng `CIBlendWithMask`/vImage. |
| A10 | P2 (M4) | Thumbnail lớp ảnh dùng ảnh gốc đầy đủ. | `ImagePipeline.swift:514` | Dùng `sourceImage(asset, samplingScale: 64/edge)`. |
| A11 | P2 | Hit-test trên lớp có mask lớn (mask 40 MP = 40 MB, vượt cache 16 MB) rasterize lại ở mỗi click. Mọi lớp đều qua `CIPerspectiveTransform`/`CIColorMatrix`, kể cả khi transform là affine hay opacity = 1. | `ImagePipeline.swift:488,504,546` | Hit-test chỉ cần ROI 1 px. Dùng nhánh affine `transformed(by:)`. Bỏ ColorMatrix khi opacity = 1. |
| A12 | P2 | Preview Làm mờ/che chép lại cả ảnh trên CPU sau mỗi lần kéo slider. Khóa cache gồm cả `strength`, nên tick nào cũng tính lại patch. | `PrivacyEngine.swift:39-58` | Ghép patch lên canvas bằng một layer overlay. Lượng tử hóa `strength` khi đang kéo. |
| A13 | P3 | `BoundedRasterCache` tìm tuyến tính; `DocumentHistory.record` tính lại tổng byte trong vòng lặp; histogram dùng vòng lặp `Double`. | nhiều nơi | Dictionary + LRU; tính dồn; `CIAreaHistogram`. Lợi ích nhỏ, theo M6. |

**So với bản nháp trước:** "làm mới workspace" và "so sánh khóa" hạ từ P0/P1 xuống P1/P3. Cong trang (A3) lên P0. Gaussian nền scan (khoảng 2 ms ở 100 %) bỏ khỏi danh sách ưu tiên.

## 3. Giao diện

### 3.1 Workspace chỉnh sửa (ảnh 01–03)

| # | Mức | Quan sát | Đề xuất |
|---|---|---|---|
| B1 | P0 | **Panel phải lẫn lộn cấp thông tin.** Tab Thuộc tính gồm màu tiền cảnh/nền (thuộc công cụ), Điều chỉnh, Mặt nạ, Thiết lập, Histogram, Đường cong, Levels… thành một cột rất dài. Khối Màu cao khoảng 150 pt luôn chiếm phía trên. **Lớp** bị giấu sau tab riêng, với nhiều khoảng trống. | Chia hai vùng cố định: trên là **Thuộc tính của lớp đang chọn**, dưới là **Lớp \| Lịch sử** luôn hiện, có thể kéo đổi tỉ lệ. Chuyển Màu thành popover từ ô màu ở thanh công cụ. Gom Điều chỉnh thành các mục thu gọn: Ánh sáng, Màu, Levels/Curves, Chi tiết, Mặt nạ. |
| B2 | P1 | **Bộ chuyển chế độ 5 nút xếp 2-2-1** (Ảnh thẻ chiếm cả hàng). Dòng mô tả nằm dưới và lặp lại ý của panel bên dưới. Nút thu gọn "»" lơ lửng giữa hàng. | Thanh 5 biểu tượng đều nhau có tooltip. Nút thu gọn đặt trong header. Bỏ dòng mô tả. |
| B3 | P1 | **Control giữ chỗ:** popup chế độ hòa trộn luôn tắt và chỉ có 1 mục (`SidebarView.swift:121`). Hủy/Áp dụng luôn hiện ở trạng thái tắt. Màn hình chào vẫn hiện thước, dải tab trống và tùy chọn công cụ bị tắt. | Triển khai blend mode (Core Image có sẵn) hoặc bỏ popup. Hủy/Áp dụng chỉ hiện khi có phiên. Ẩn thước, tab và tùy chọn khi chưa có tài liệu. |
| B4 | P1 | **Thang chữ và kích thước rời rạc:** 10 cỡ chữ (9 → 32), chiều cao control 16/18/22/24/26/28/30. Khoảng 120 frame `NSRect` viết tay, chỉ 30 constraint. | Đặt token trong `WorkspaceStyle`: chữ 11/12/13 semibold; control 22/28; lưới 4/8 pt; lề 12. Chuyển dần panel sang `NSStackView`/`NSGridView`. |
| B5 | P1 | Histogram chỉ cao khoảng 30 pt; câu trợ giúp dưới Đường cong bị cắt. | Histogram làm nền của ô Đường cong (160–180 pt). Câu trợ giúp cho xuống dòng hoặc chuyển thành tooltip. |
| B6 | P2 | Danh sách Lớp: nút thao tác nằm sát đáy, xa danh sách; thanh cuộn hiện cả khi chỉ có 1 lớp. | Đưa thanh nút lên ngay dưới danh sách; dùng `autohidesScrollers`. |
| B7 | P2 | Zoom hiển thị "215,94 %". | Làm tròn khi hiển thị; ⌘+/⌘− nhảy theo mức chuẩn 25/33/50/67/100/200/400 %. |
| B8 | P2 | Ô màu dạng viên thuốc; ô trắng lẫn vào panel sáng; chip dưới R/G/B không có nhãn. | Thêm viền 1 px `separatorColor`, dùng ô vuông bo nhẹ, gắn nhãn hoặc tooltip. |

### 3.2 Tiện ích (ảnh 04–07)

| # | Mức | Quan sát | Đề xuất |
|---|---|---|---|
| C1 | P1 | **Mẫu chung:** cả bốn panel là một cột nút xám cùng trọng số, nên **không có nút chính**. Trợ giúp lặp ba lần (dưới bộ chuyển, đầu panel, cuối panel). Không có nhóm hay đường phân cách. | Bố cục chung cho mọi tiện ích: **Nguồn/Phạm vi → Tùy chọn → Kết quả → Hành động chính** (nút `.borderedProminent` ở cuối, cố định). Trợ giúp chỉ giữ 1 dòng, phần chi tiết đưa vào nút (?). |
| C2 | P1 | **OCR:** "Đọc toàn ảnh" thực ra chỉ đặt phạm vi chứ không chạy, dễ hiểu nhầm, vì nút chạy là "Nhận dạng chữ". Ô kết quả không hiển thị độ tin cậy của từng dòng và không làm nổi vùng tương ứng trên ảnh. | Đổi thành segmented **[Toàn ảnh \| Vùng chọn]** cộng một nút chính **Nhận dạng**. Kết quả theo dòng: rê chuột vào dòng thì vùng trên canvas sáng lên; dòng có độ tin cậy < 0,5 được đánh dấu để rà soát. |
| C3 | P1 | **Bảng ảnh:** quản lý mẫu bố cục (Lưu/Đổi tên/Xóa mẫu) nằm *giữa* danh sách ảnh và các trường nội dung. Không có xem trước trang trong panel. Nút Xuất PDF/PNG/In xếp dọc ở cuối cột dài. | Thứ tự: Ảnh (danh sách, kéo thả) → Bố cục (số ảnh/trang, hướng, mẫu dạng menu) → Chữ → xem trước trang thu nhỏ → hàng nút [In…] [Xuất ▾]. |
| C4 | P1 | **Làm mờ/che:** slider "Mức độ làm mờ/khảm" vẫn bật khi chọn "Che đen", dù không có tác dụng. Đoạn trợ giúp bảo mật 8 dòng. "Chốt" và "Hủy vùng" có cùng trọng số. | Ẩn slider khi chọn Che đen. Rút cảnh báo bảo mật thành một callout màu cam. "Chốt" là nút chính, "Hủy" là nút phụ. |
| C5 | P1 | **Ảnh thẻ:** thước "cm" của canvas vẫn hiện phía trên hai ảnh xem trước, nhưng số trên thước không khớp với ảnh xem trước. Các ô "Màu phông cần loại bỏ" hiện cả khi đang ở chế độ *Tự động chọn chủ thể*. Thanh tùy chọn vẫn hiện công cụ Bàn tay. | Ẩn thước và thanh tùy chọn khi đang ở màn trình bày tiện ích. Chỉ hiện ô màu khóa khi chọn phương pháp theo màu. Hiện khung cắt cùng kích thước thật (mm) trên ảnh xem trước. |

### 3.3 Xuất, In, Cài đặt (ảnh 08–10)

| # | Mức | Quan sát | Đề xuất |
|---|---|---|---|
| D0 | P1 | **Lệnh menu chạy im lặng:** khi đang ở màn Ảnh thẻ, chọn Tệp ▸ Xuất ảnh… không mở gì và cũng không báo gì. Phải quay về Chỉnh sửa thì mới mở được. | Hoặc tắt (disable) mục menu kèm tooltip lý do, hoặc tự đóng màn tiện ích rồi mở hộp thoại Xuất. |
| D1 | P2 | **Xuất:** chỉ có PNG/JPEG, trong khi Lưu đã hỗ trợ HEIC. Không ước tính dung lượng. Preview nhỏ, không xem được 100 % để kiểm chất lượng JPEG. Ô "Màu nền đặc" là viên trắng không viền. "Xuất nhanh" (preset) nằm góc trái dưới, tách xa phần định dạng. | Thêm HEIC; ước tính dung lượng sau khi debounce; xem 100 % một vùng; đưa preset lên đầu hộp thoại. |
| D1b | P2 | **In:** có cảnh báo hữu ích "64 PPI hiệu dụng — dưới 150 PPI, có thể thiếu nét", nhưng chỉ là chữ xám nhỏ dưới ảnh xem trước. "Ảnh trên trang" là ô gõ tự do. | Hiện cảnh báo PPI thấp thành callout màu cam cạnh nút In. Dùng stepper hoặc popup 1/2/4/6 cho số ảnh. |
| D2 | P2 | Xuất và In dùng frame cố định (680×496, 740×535); nhãn và trường cách nhau theo bước 43 px viết tay. Nút dùng "..." thay vì "…". | Dùng `NSGridView` để nhãn VI/EN dài vẫn thẳng cột; đổi sang ký tự "…". |
| D3 | P3 | **Cài đặt** sạch, đúng chuẩn macOS. Trang Hiệu năng chỉ có 1 tùy chọn; cache 256 MB và 100 bước lịch sử đang viết cứng. Tiêu đề cửa sổ là "Cài đặt..." (có dấu ba chấm). | Thêm "Bộ nhớ đệm" và "Số bước lịch sử". Bỏ "..." khỏi tiêu đề cửa sổ. |

### 3.4 Chế độ tối

Tính từ token trong `WorkspaceStyle` (WCAG khuyến nghị tối thiểu 3:1 cho thành phần không phải chữ):

| Cặp | Tối | Sáng |
|---|---|---|
| Chữ / panel | 10,0 : 1 | 13,5 : 1 |
| **Nút đang chọn / panel** | **1,12 : 1** | 1,50 : 1 |
| Nút thường / panel | 1,28 : 1 | 1,25 : 1 |
| Đường phân cách / panel | 1,48 : 1 | 1,82 : 1 |
| Panel / canvas | 1,18 : 1 | 1,38 : 1 |

- **E1 (P1), đã xác nhận trên build 23 (ảnh 11, 12):** ở chế độ tối, trạng thái *đang chọn* (51/255) còn **tối hơn** nút thường (60/255). Công cụ Bàn tay đang chọn hoàn toàn không phân biệt được trên thanh công cụ, trong khi ở chế độ sáng vẫn thấy ô nền. Nên dùng nền `controlAccentColor` khoảng 25 % kèm biểu tượng màu accent, như cách tab tiện ích đang chọn đã làm.
- **E2 (P1):** nền vùng ảnh "Xám sáng" giữ nguyên khi chuyển sang tối, tạo một khối sáng chói giữa giao diện tối (ảnh 11). Mặc định nền vùng ảnh nên theo theme (xám tối ở chế độ tối), trừ khi người dùng đã chọn rõ.
- **E3 (P2):** nút bị tắt (Hủy/Áp dụng) gần như biến mất trên nền tối. Kết hợp với B3, bớt control tắt sẽ giải quyết phần lớn.

## 4. Kiến trúc và nợ kỹ thuật

- **F1:** mô-đun Điều tra (~2.300 dòng) đã ẩn khỏi UI, nhưng **OCR vẫn chạy qua `InvestigationAnalysisEngine`**, và `DocumentCoordinator` vẫn mở `.paxis` có tham chiếu điều tra. Cần tách `OCREngine` riêng trước, rồi mới quyết định xóa hay giữ phần reader tương thích.
- **F2:** máy hiện **chưa có Metal Toolchain** (`xcodebuild -showComponent MetalToolchain` báo `uninstalled`), nên `scripts/check.sh`/`build.sh` sẽ fail ở bước biên dịch kernel. Cài bằng `xcodebuild -downloadComponent MetalToolchain` trước đợt sửa tiếp theo.

## 5. Lộ trình đề xuất

1. **Đợt 1, vẽ và scan (A1, A2, A3) — đã làm 13/11, xem mục 6:** vẽ nét tăng dần, nướng lớp paint, ROI cong/perspective. Tiêu chí đạt (đo lại M1/M2/M3/M5): nét 1 200 điểm dưới 16 ms/khung; 300 nét dưới 40 ms; pan có paint dưới 33 ms; scan cong ở 100 % dưới 50 ms.
2. **Đợt 2, panel phải và theme (B1–B3, B6, B8, D0, E1, E2) — đã làm 13/11, xem mục 7:** Thuộc tính/Lớp cố định, bỏ control giữ chỗ, sửa trạng thái chọn ở chế độ tối.
3. **Đợt 3, tiện ích (C1–C5, A7, A8):** bố cục chung có nút chính, sắp dòng OCR, PDF vector — đã làm 13/11, xem mục 8 (A8 giữ nguyên theo đặc tả).
4. **Đợt 4, chuẩn hóa (B4, B5, B7, A4–A6, A9–A13, D1–D3, F1)** — đã làm 13/11, xem mục 8–9.

Mỗi đợt cần qua các gate hiện có: full Debug test, benchmark Release, kiểm native VI/EN, không có constraint warning. Đưa `ReviewMeasurementTests` thành benchmark opt-in để giữ số trước/sau.

## 6. Kết quả đợt 1 (13/11/2026) — A1, A2, A3

**Đã sửa (chưa commit):**

- **A1, nét cọ** (`PaintRasterizer.swift`):
  - Nguyên nhân gốc: `drawRadialGradient` vẫn tô shading trên toàn bộ vùng clip, kể cả khi bỏ cờ `drawsAfterEndLocation`. Vì vậy mỗi dab mềm tốn công theo diện tích cả mask. Đã clip vào ô của từng dab; pixel không đổi.
  - Thêm `GrowingStrokeCache`: nét đang vẽ giữ bitmap và chỉ vẽ dab của các đoạn mới. Phép `lighten` có tính giao hoán nên kết quả bằng vẽ lại từ đầu. Bitmap được cấp phát kèm lề và nới theo cấp số nhân; giới hạn 4 mục, tổng 32 MP. Chỉ dùng cho viewport.
- **A2, lớp paint** (`ImagePipeline.swift`):
  - Viewport nướng các nét đã commit thành một raster half-float tuyến tính, ở mức lũy thừa 2 theo zoom. Chỉ nét mới nhất chạy dạng graph sống.
  - Nướng tăng dần: dùng lại bản nướng của tiền tố ngắn hơn, nên thêm một nét chỉ tốn chi phí một nét.
  - RGBA8 sRGB đã thử và bị loại, vì làm lệch màu vùng nửa trong suốt tới 59/255.
  - Xuất ảnh, lấy mẫu, hit-test và thumbnail vẫn dùng graph chính xác như cũ.
  - Tổng cache phái sinh vẫn 192 MiB: text/shape 24, clip 24, bake 48.
- **A3, ROI:**
  - Kernel cong trang chỉ đọc phần quầng `0,12·|curve|·kích thước`.
  - Kernel phối cảnh dùng bao của 4 góc khi mẫu số cùng dấu; ngược lại giữ toàn bộ nguồn.
- **Core:** thêm `public init` cho `LayerBounds`.
- **Test mới:** `RenderOptimizationTests`, 7 ca:
  - dab mềm không vượt bán kính;
  - `samples(from:)` ghép lại đúng bằng `samples()`;
  - nét vẽ tăng dần khớp với graph sống;
  - bake khớp với graph sống;
  - nướng tăng dần khớp với nướng mới;
  - ROI phối cảnh bao mọi điểm được lấy mẫu;
  - scan cong khi render theo vùng bằng ảnh cắt từ bản render đầy đủ.

**Số đo Release trước/sau** (cùng máy, cùng test; [do-hieu-nang-sau-dot1.json](bang-chung/DANH-GIA-20261112/do-hieu-nang-sau-dot1.json)):

| Ca | Trước | Sau | Mục tiêu |
|---|---|---|---|
| M1: nét đang vẽ, 50 / 200 / 600 / 1 200 điểm | 40 / 90 / 1 636 / 4 838 ms | **17 / 10 / 9 / 11 ms** | < 16 ms ✓ (khung đầu ở 50 điểm 17 ms, do cấp phát) |
| M2: 300 nét, lần đầu / cache ấm | 11 559 / 354 ms | **543 / 23 ms** | < 40 ms ✓ |
| M3: pan có 300 nét | 382 ms | **12 ms** | < 33 ms ✓ |
| M5: scan cong ở zoom 100 % | 1 674 ms | **27 ms** | < 50 ms ✓ |
| M7: khung đầu sau khi thêm nét thứ 302 | — | 48 ms | (nướng tăng dần) |
| M8: 300 nét ở zoom 100 %, khung dừng / pan | — | 46 / 4 ms | bake 24 MP vượt ngân sách nên chạy graph sống |

**Kiểm thử:** toàn bộ test Debug trên bản chép: 280 ca, 269 qua, 10 bỏ qua, 1 lỗi. Ca lỗi là `ProjectDocumentTests` so `/tmp` với `/private/tmp`; nó cũng lỗi y hệt trên mã gốc chưa sửa đặt cùng thư mục tạm, nên là lỗi môi trường. Nhóm paint (52 ca) đã chạy lại sau bản sửa cuối và đều qua. Build/test chạy trên bản chép dùng lại `Perspective.metallib` của bản cài 23, vì máy chưa có Metal Toolchain; kernel không đổi.

**Còn lại:**

- Ở zoom ≥ 100 % trên canvas lớn, bake vượt ngân sách, nên khung dừng vẫn chạy graph sống (46 ms với 300 nét). Muốn xử lý cần bake theo tile.
- Chưa đo trên app thật bằng chuột/bút.
- `scripts/check.sh` trong repo cần Metal Toolchain mới chạy được.

## 7. Kết quả đợt 2 (13/11/2026): panel phải và theme

**Đã sửa (chưa commit):**

| Mục | Thay đổi | Tệp |
|---|---|---|
| B1 | Panel Chỉnh sửa chia hai vùng cố định. Phía trên là **Thuộc tính** (điều chỉnh / nội dung của lớp đang chọn). Phía dưới là **Lớp \| Lịch sử**, luôn hiện. Ở giữa có thanh chia kéo được, lưu tỉ lệ trong phiên, giới hạn 20–75 %. Khối Màu được chuyển ra khỏi panel. | `SidebarView.swift` |
| B2 | Năm nút chế độ đều nhau, chỉ biểu tượng, trên một hàng. Tên và mô tả chế độ chuyển thành tooltip / accessibility. Nút thu gọn nằm cùng hàng header. Dòng mô tả cũ được ẩn. | `SidebarView.swift` |
| B3 | Bỏ popup chế độ hòa trộn luôn tắt. Hủy/Áp dụng chỉ hiện khi có phiên chỉnh sửa. Màn hình chào không còn thước, dải tab trống, tùy chọn công cụ hay control lớp bị tắt. | `SidebarView.swift`, `OptionsBarView.swift`, `WorkspaceWindowController.swift` |
| B6 | Thanh nút lớp nằm ngay dưới danh sách trong vùng Lớp. Thanh cuộn tự ẩn. | `SidebarView.swift` |
| B8 | Màu HEX / Alpha / RGB / màu gần đây chuyển vào **popover** mở từ nút bảng màu dưới hai ô màu trên thanh công cụ. Ô màu có viền, hàng "Màu gần đây" có nhãn. | `ToolsRailView.swift`, `ColorControlsView.swift`, `WorkspaceWindowController.swift` |
| D0 | Lưu / Lưu thành / Xuất / In khi còn bản xem trước làm mờ hoặc tách nền chưa chốt: trước đây im lặng, giờ hiện sheet "Bản xem trước chưa được áp dụng" với **Bỏ xem trước và tiếp tục** / **Quay lại**. Khi đang ghi (commit) thì không có nút bỏ. Tài liệu không đổi khi bỏ xem trước. | `DocumentUtilitiesController.swift`, `AppDelegate.swift`, `IDPhotoController.swift` |
| E1 | Nút đang chọn (công cụ và chế độ) dùng nền màu nhấn khoảng 22 % kèm biểu tượng màu nhấn ở cả hai theme. Token `WorkspaceStyle.selected` (tối hơn nút thường ở chế độ tối) đã bị bỏ. | `WorkspaceControls.swift`, `SidebarView.swift` |
| E2 | Thêm nền vùng ảnh **"Theo giao diện"** làm mặc định mới: xám tối ở chế độ tối, xám sáng ở chế độ sáng, cập nhật ngay khi đổi theme. Lựa chọn rõ ràng đã lưu (Xám tối / vừa / sáng) được giữ nguyên. | `WorkspacePreferences.swift`, `DocumentCanvasView.swift`, `SettingsWindowController.swift` |

Thêm 4 chuỗi vi/en: `settings.background.automatic`, `utility.outputBlockedTitle`, `utility.discardPreviewContinue`, `utility.returnToPreview`.

**Test:**

- Thêm `PanelRedesignTests` (5 ca):
  - màn hình chào và nút phiên;
  - Thuộc tính + Lớp cùng hiện, thanh chia có giới hạn, không còn popup giữ chỗ, popover màu;
  - tint màu nhấn;
  - nền theo theme và giải mã giá trị cũ;
  - sheet khi xuất bị chặn, "Quay lại" giữ nguyên xem trước.
- Cập nhật 4 test đang khóa bố cục cũ, theo đúng hành vi mới (không nới điều kiện):
  - `BasicToolsWorkspaceTests`: tab dưới có 2 mục; Thuộc tính và Lớp cùng hiện.
  - `WorkspaceRefinementTests`: nút chế độ chỉ biểu tượng, rộng bằng nhau; chỉ số nền vùng ảnh dịch 1.
  - `WorkspaceTests`: thông báo lịch sử chuyển sang `listMessage`.
  - `MultiLayerPerspectiveTests`: focus Thuộc tính không còn đổi tab dưới.

**Kết quả:** toàn bộ test Debug trên bản chép: 285 ca, 274 qua, 10 bỏ qua, 1 lỗi. Ca lỗi là `ProjectDocumentTests` so `/tmp` với `/private/tmp`, cùng lỗi môi trường đã xác nhận ở đợt 1. Không có cảnh báo constraint. Localization: 852 khóa vi/en khớp.

**Kiểm bằng mắt** trên bản Debug của mã mới (ảnh 13–17):

- **Sáng** (ảnh 13): Thuộc tính ở trên, Lớp ở dưới.
- **Popover màu** (ảnh 14).
- **Tối** (ảnh 15, 17):
  - Công cụ Bàn tay có màu nhấn rõ.
  - Nút chế độ đang chọn ban đầu vẫn mờ, vì là nút hệ thống. Ảnh 15 chụp trước khi sửa; đã chuyển sang `WorkspaceButton`, kết quả ở ảnh 17.
- **Màn hình chào** (ảnh 16).
- Tùy chọn giao diện được đổi tạm sang Tối để chụp, rồi trả về `system` (đã đọc lại bằng `defaults read`).

**Còn lại / chưa kiểm:**

- Nền "Theo giao diện" chỉ kiểm bằng test, vì bản cài đang lưu lựa chọn "Xám sáng" và lựa chọn đó được giữ nguyên. Muốn dùng nền theo theme, chọn **Cài đặt ▸ Không gian ▸ Nền vùng ảnh ▸ Theo giao diện**.
- Mục "nhóm điều chỉnh thành các mục thu gọn" trong B1 chưa làm (thuộc `AdjustmentControlsView`, nên làm cùng B4/B5 ở đợt 4).
- Chưa kiểm giao diện tiếng Anh bằng mắt (test hosted đã chạy cả VI/EN).
- Bản Debug dùng chung UserDefaults với bản cài: có thể đã ghi lại màu gần đây và khung cửa sổ.

## 8. Kết quả đợt 3 và đợt 4 (13/11/2026)

**Đợt 3, tiện ích**

| Mục | Thay đổi | Tệp |
|---|---|---|
| F1 | Tách nhận dạng chữ ra `OCREngine`. `InvestigationAnalysisEngine` chỉ còn chuyển tiếp, nên API điều tra giữ nguyên. Tiện ích OCR không còn phụ thuộc mô-đun Điều tra. | `Utilities/OCREngine.swift`, `InvestigationAnalysisEngine.swift` |
| A7 | **Thứ tự đọc theo hàng:** hai đoạn cùng hàng nếu chồng lấn dọc ≥ 50 % chiều cao của đoạn thấp hơn; trong hàng sắp theo x. Đoạn cùng hàng nối bằng tab (nhãn/giá trị, ô bảng). Trạng thái báo số dòng có độ tin cậy < 0,5 cần rà soát. **Giữ nguyên** việc ép chạy CPU (chống treo Neural Engine, đã ghi trong mã) và `usesLanguageCorrection = false`: cả hai cần bộ ảnh thật để chứng minh lợi ích. | `OCREngine.swift`, `DocumentUtilitiesController.swift` |
| C1 | Bố cục chung cho các tiện ích: Tiêu đề → nhóm (Nguồn/Tùy chọn/Kết quả/Đầu ra) → **nút chính màu nhấn**. Mô tả chế độ chỉ còn ở tooltip header và một dòng dưới tiêu đề. | `UtilityViews.swift` (`section`, `callout`, `prominent`) |
| C2 | OCR: ô chọn **[Toàn ảnh \| Vùng chọn]** thay cho hai nút trông giống nhau. "Nhận dạng chữ" là nút chính. | `DocumentUtilitiesController.swift` |
| C3 | Bảng ảnh xếp lại: Danh sách ảnh (thêm/sắp/chú thích) → Bố cục trang → Chữ trên trang → Mẫu bố cục → Đầu ra ([In…] [PNG] + **Xuất PDF** là nút chính). | như trên |
| C4 | Làm mờ/che: nhóm "Vùng cần bảo mật" / "Cách bảo mật". **Ẩn** thanh cường độ khi chọn Che đen. Cảnh báo chia sẻ là callout màu cam. "Chốt" là nút chính. | như trên |
| C5 | Ảnh thẻ: ô màu khóa chỉ hiện với phương pháp màu tùy chọn; ô màu nền chỉ hiện với nền tùy chọn; ngưỡng/mềm mép/viền xanh ẩn ở chế độ tự động. Khi màn tiện ích đang mở, **thước và tùy chọn công cụ được ẩn**. | `IDPhotoController.swift`, `WorkspaceWindowController.swift`, `OptionsBarView.swift` |
| A8 | **Không làm, theo thiết kế.** Đặc tả U03 ghi "Raster PDF all pages 300 PPI", và `testPhotoSheetPDFHasA4PagesAndNoSelectableTextOrHiddenOriginal` khóa yêu cầu: PDF không có chữ chọn được, tên tệp nguồn hay byte ảnh gốc. Đề xuất "PDF vector" ở mục 2 là **sai** với yêu cầu bảo mật này. | — |

**Đợt 4, thuật toán**

| Mục | Kết quả |
|---|---|
| A5 | `ViewportTexturePool`: texture viewport được dùng lại khi `TextureFrame` giải phóng. Texture chỉ được giao lại sau khi đã có 2 khung mới hơn, để không ghi đè lúc GPU còn đọc khung trình chiếu. |
| A10 | Thumbnail lớp ảnh giải mã ở ảnh lũy thừa 2 ≥ 256 px thay vì ảnh gốc: 31–37 ms → **17–23 ms** (M4). |
| A11 | Hit-test mặt nạ render 1 px từ graph thay vì raster cả mặt nạ. Bỏ `CIColorMatrix` khi độ mờ 100 %. Lớp chỉ dịch nguyên pixel dùng phép dịch, không qua lấy mẫu phối cảnh (khớp từng pixel với pipeline không cache). |
| A12 | Cường độ làm mờ được làm tròn: kéo slider dùng lại patch đã cache, và bản chốt khớp đúng bản xem trước. |
| A13 | `DocumentHistory.record` chỉ tính lại tổng byte sau mỗi lần cắt bớt; digest SHA-256 hex hóa bằng bảng tra. Không đổi cache sang Dictionary, vì M6 đo so sánh khóa chỉ 8,5 µs. |
| A4, A6, A9 | **Đóng bằng số đo.** A4: pan có 300 nét 11–12 ms sau đợt 1 (mục tiêu < 33). A6: làm mới UI 1,1–1,5 ms; gộp thông báo theo khung sẽ đổi tính đồng bộ mà nhiều test và luồng UI dựa vào. A9: Vision chạy độ phân giải đầy đủ chỉ khi bấm áp dụng, còn xem trước ≤ 1024 px. |

**Đợt 4, giao diện**

| Mục | Kết quả |
|---|---|
| B1 (phần còn lại) | Điều chỉnh chia 4 nhóm **thu gọn được**: Đường cong & Levels, Ánh sáng, Màu, Chi tiết. |
| B4 | Token `WorkspaceStyle.TextSize` (10/11/12/13) và `Metric` (22/28, lề 12, lưới 4/8). Đưa các chỗ lệch về thang: thanh tùy chọn cọ 10 → 11, ô kết quả OCR 14 → 13, tiêu đề panel 13 semibold. Chưa chuyển hết frame viết tay sang `NSStackView`/`NSGridView`. |
| B5 | Histogram (thang log) vẽ ngay trong ô Đường cong, cao 160 pt. Bỏ dải histogram 34 pt riêng. Câu hướng dẫn xuống dòng thay vì bị cắt. |
| B7 | Zoom hiển thị số tròn (216 %, dưới 10 % có 1 chữ số lẻ). ⌘+/⌘− đi theo bậc chuẩn 5 … 66,7 / 100 / 150 / 200 … 1600 %. |
| D1 | Xuất thêm **HEIC** (giữ trong suốt, có chất lượng). **Ước tính dung lượng** từ bản xem trước đã mã hóa. Nhãn chất lượng/trong suốt ghi rõ áp dụng cho JPEG/HEIC hoặc PNG/HEIC. |
| D1b | Hộp thoại In: cảnh báo độ phân giải hiệu dụng < 150 PPI hiện màu cam có ⚠︎. |
| D2 | **Không phải lỗi.** Chuỗi đã dùng "…" sẵn; "..." ghi ở mục 3 là do công cụ trợ năng hiển thị lại. |
| D3 | Tiêu đề cửa sổ Cài đặt là "Cài đặt" (không có "…"). **Không thêm** tùy chọn cache/số bước lịch sử: 256 MiB và 100 bước là giới hạn đã chốt trong tài liệu hiệu năng và nghiệm thu (KNOWN_ISSUES: "cache 256 MiB giữ nguyên"). |

**Test mới:**

- `UtilityRefinementTests` (2 ca): thứ tự đọc OCR khi lệch 1 px, nối tab, đếm dòng tin cậy thấp; panel tiện ích (ô chọn phạm vi, nút chính, ẩn thanh cường độ, callout, control Ảnh thẻ theo phương pháp, ẩn thước khi ở màn tiện ích).
- `PolishTests` (5 ca): bậc zoom và số hiển thị; xuất HEIC và ước tính; pool texture chỉ dùng lại sau 2 khung, không giao lại khung đang dùng; dịch nguyên pixel khớp pipeline không cache; nhóm điều chỉnh thu gọn được và histogram nằm trong đường cong.
- Hai test `ExportTests` lặp `ExportFormat.allCases` được sửa để ghi đúng phần mở rộng (HEIC không còn ghi vào `.jpg`).

**Kiểm bằng mắt** (ảnh 18–23): nhóm điều chỉnh và histogram, OCR, Làm mờ/che, Ảnh thẻ, Bảng ảnh, Xuất có ước tính.

## 9. Tổng kết sau 4 đợt

**Kiểm thử cuối** (bản chép trong thư mục tạm, cùng mã với cây làm việc):

- Core: 35/35 qua.
- App: 292 ca, gồm 281 qua, 10 bỏ qua (Telex/IME, fixture chân dung, benchmark opt-in như trước) và 1 lỗi. Ca lỗi là `ProjectDocumentTests` so `/tmp` với `/private/tmp`; nó lỗi y hệt trên mã gốc chưa sửa khi đặt trong thư mục tạm, nên là lỗi môi trường.
- 0 cảnh báo constraint; localization 865 khóa vi/en khớp; project khớp danh sách nguồn.

**Hiệu năng Release** (M1 Pro, ảnh 6000×4000; [lần 1](bang-chung/DANH-GIA-20261112/do-hieu-nang-cuoi-lan1.json), [lần 2](bang-chung/DANH-GIA-20261112/do-hieu-nang-cuoi-lan2.json)). Lần 1 chạy lúc máy đang build (load average 10–18), nên các ca "lần đầu" bị nhiễu; bảng dùng lần 2.

| Ca | Ban đầu | Cuối |
|---|---|---|
| Nét đang vẽ, 1 200 điểm | 4 838 ms | **11 ms** (khung đầu tiên 21–25 ms do cấp phát) |
| 300 nét, cache ấm / lần đầu | 354 ms / 11,6 s | **24 ms / 0,5 s** |
| Pan có 300 nét | 382 ms | **11 ms** |
| Scan cong ở zoom 100 % | 1 674 ms | **19–27 ms** |
| Thumbnail lớp có điều chỉnh | 44 ms | **17–23 ms** |
| 300 nét ở zoom 100 %, khung dừng | — | 40 ms (graph sống, bake vượt ngân sách) |

**Trạng thái từng mục** (sau mục 10)

| Trạng thái | Mục |
|---|---|
| Đã sửa | A1, A2, A3, A4 (qua A2 + bake theo vùng), A5, A6, A7 (thứ tự đọc), A9, A10, A11, A12, A13 (phần cần), B1, B2, B3, B4, B5, B6, B7, B8, B9/F1 (đã xóa mô-đun), C1–C5, D0, D1, D1b, D3 (tiêu đề), E1, E2, E3 (qua B3), F2 |
| Giữ nguyên theo thiết kế/đặc tả | A8 (PDF raster, đặc tả U03), A7 (ép CPU, language correction), D3 (không thêm tùy chọn cache/lịch sử — giới hạn đã chốt) |
| Không phải lỗi | D2 |

## 10. Hoàn tất các mục còn mở (13/11/2026)

| Mục | Kết quả |
|---|---|
| Ca test lỗi `ProjectDocumentTests` | Lỗi nằm ở test, không ở app: app cố ý lưu `fileURL` đã resolve symlink, còn test so với đường dẫn chưa resolve (lệch khi chạy dưới `/tmp` → `/private/tmp`). Test giờ so với `external.resolvingSymlinksInPath()`. **Qua.** |
| A4 / bake theo vùng | Khi bake cả lớp vượt ngân sách (zoom ≥ 100 % trên canvas lớn), pipeline nướng riêng vùng đang nhìn thấy, thêm lề 25 % và căn lưới 256 px; vẫn nướng tăng dần như cũ. M8 (300 nét, zoom 100 %, khung dừng): **40 → 25,5 ms**. Test `testRegionBakeAtFullZoomMatchesLiveGraph`. |
| A6 | Mỗi điểm cọ chỉ yêu cầu canvas vẽ lại (`canvasChanged`); panel làm mới một lần khi chốt nét. Nếu host không gắn callback thì quay về `changed`, nên các test cũ giữ nguyên hành vi. |
| A9 | Chuyển mặt nạ Vision float → 8-bit bằng vDSP theo hàng; hàng có NaN/∞ dùng lại công thức cũ. Test so từng byte với công thức vô hướng. |
| B4 | Hộp thoại Xuất và In chuyển sang `WorkspaceStyle.formGrid` (`NSGridView`): cột nhãn tự co theo ngôn ngữ, control cùng độ rộng. Bố cục workspace chính vẫn tính frame trong `layout()`, nhưng từ token `Metric`/`TextSize` chứ không còn số đặt tay rời rạc; đã kiểm ở các độ rộng panel 260/300/420 và cửa sổ 1100×700. |
| Kiểm bằng con trỏ thật | Kéo chuột thật vẽ nét cọ trên bản chép ảnh mẫu (ảnh 25, 26): nét mềm đúng, lớp Paint xuất hiện sau khi chốt, hoàn tác về trạng thái "Đã lưu". |
| Độ trễ trên bản Release thật | `scripts/build.sh Release` thành công (sau khi xóa mô-đun). Mở bản Release với `PHOTOAXIS_PERFORMANCE_TRACE` (cơ chế đo sẵn có của app), 4 lần kéo cuộn + 4 nét cọ bằng sự kiện chuột thật, 102 khung ([trace](bang-chung/DANH-GIA-20261112/trace-release-con-tro-that.json)): **yêu cầu vẽ → khung lên màn hình trung vị 30,6 ms, p95 39 ms**; nhịp khung khi kéo **16,7 ms (≈ 60 fps)**, p95 33,3 ms. Vì yêu cầu vẽ được gọi đồng bộ trong `mouseDragged`, độ trễ con trỏ → hiển thị ≈ con số này cộng thời gian hệ thống chuyển sự kiện. **Giới hạn:** sự kiện được bơm vào app chạy nền nên `NSApp.currentEvent` trống, app không ghi `inputTime` cho khung đang kéo (3 mẫu có `inputTime` là khung chốt, hẹn 150 ms sau lần nhập cuối theo thiết kế). Độ trễ phần cứng chuột/bút thật cần một người vẽ tay trên máy. |
| Độ trễ con trỏ → hiển thị (app ở phía trước) | Đo lại khi app đứng trước, có quyền điều khiển toàn màn hình, nên app ghi được `inputTime`. Gồm 4 lần kéo bằng Bàn tay và 4 nét cọ trên `review-sample.jpg`, zoom 247 %, được 100 khung, trong đó 91 khung có `inputTime` ([trace](bang-chung/DANH-GIA-20261112/trace-release-truoc-mat-co-inputtime.json), ảnh 28). **Sự kiện nhập → khung lên màn hình: trung vị 37,1 ms, p95 45,7 ms, tối đa 53,8 ms.** Yêu cầu vẽ → khung lên màn hình: trung vị 28,6 ms, p95 36,9 ms. Nhịp khung 16,7 ms (≈ 60 fps). Khoảng ≈ 8,5 ms còn lại là thời gian từ lúc nhận sự kiện đến khi gửi yêu cầu vẽ. Sau khi đo, đã hoàn tác cả 4 nét về "Saved" và thoát mà không lưu. Hiện tượng mất nét khi kéo ngay sau lúc bấm chọn công cụ được phân tích ở dòng dưới. |
| Mất nét/kéo khi thao tác nhanh | Đã làm thí nghiệm có đối chứng trên bản Release, app ở phía trước, 10 biến thể. **Mất:** kéo 0,3–0,6 s sau một lần bấm vào nút ở thanh công cụ, cả khi bấm lại đúng công cụ đang chọn; kéo ngay sau khi bấm tab Lịch sử; và lần bấm thứ hai đến sát sau lần bấm đầu. **Không mất:** đổi công cụ bằng phím (B/H) rồi kéo sau 0,3 s; bấm lên canvas hoặc chỗ trống của thanh công cụ rồi kéo sau 0,3 s; bấm nút rồi kéo sau ≥ 1,5 s. Trace cho thấy lần kéo bị mất không sinh khung nào, tức sự kiện không tới canvas, không phải xử lý chậm. Khoảng nhấp đúp của máy là **1,1 s** (`com.apple.mouse.doubleClickThreshold`), khớp với ngưỡng mất. Mã app không có chỗ nào nuốt hay bỏ sự kiện: không có `nextEvent`/`discardEvents`; `clickCount` chỉ dùng để sửa lớp chữ; chọn công cụ chạy đồng bộ và không mở cửa sổ phủ nào. **Kết luận:** nhiều khả năng do sự kiện tổng hợp (con trỏ nhảy tức thời từ nút sang canvas, bị tính là nhấp liên tiếp), không phải lỗi app. Không sửa mã. Người dùng thật cần ≥ 0,3–0,5 s để di chuột từ thanh công cụ vào canvas; nếu muốn chắc chắn tuyệt đối thì cần người thử bằng chuột thật. |
| Kiểm hình 1100×700, sáng/tối, VI/EN | Một test tạm, chỉ chạy trong bản chép, chụp cửa sổ 1100×700 ở 4 tổ hợp sáng/tối × Việt/Anh cho workspace và cả 4 tiện ích (ảnh 29–33; canvas Metal không được chụp bằng `cacheDisplay` nên hiện trống). Sáng/tối và hai ngôn ngữ nhất quán, không chồng lấn. Có 3 điểm đã sửa:<br>• **Thuộc tính bị ép:** danh sách Lớp/Lịch sử lấy cố định 42 % chiều cao dù chỉ có 1 lớp, nên đường cong chỉ còn dải trên ≈ 55 pt. Giờ chiều cao mặc định bằng đúng số hàng cần hiện (ít nhất 2 hàng): 160 pt ≤ chiều cao ≤ 42 %. Kéo thanh chia thì theo ý người dùng như trước. Ở 1100×700, vùng Thuộc tính rộng thêm ≈ 64 pt, đường cong hiện ≈ gấp đôi (ảnh 29). Test `testDefaultListHeightFitsItsRowsUntilTheUserDragsTheSplitter`.<br>• **Nút tiện ích bị cắt chữ** ở panel hẹp nhất (260 pt), cả hai ngôn ngữ: test đo chữ theo `titleRect` tìm ra 12 nút, ví dụ "Gợi ý vùng gương mặt", "Chốt tách nền vào lớp", "Export this page as PNG…". Thêm `AdaptiveButtonRow`: các nút đứng cạnh nhau khi tên nào cũng vừa, không vừa thì xếp dọc, mỗi nút một dòng, rộng hết panel. Áp dụng cho mọi hàng nút của OCR, Bảng ảnh, Làm mờ/che và Ảnh thẻ (ảnh 32). Test `testUtilityButtonsFitTheNarrowestPanel` chạy cả VI/EN, 0 cảnh báo constraint.<br>• **Chuỗi tiếng Anh dài:** rút "Select regions on image" → "Select on image", "Cancel selected regions" → "Cancel selection", "Black cover — sensitive content" → "Black cover — sensitive text".<br>Bảng ảnh dài hơn chiều cao panel nhưng panel tiện ích nằm trong `NSScrollView` nên cuộn được, không phải lỗi. |
| Tiếng Anh | Chọn **English** ngay trong Cài đặt ▸ Giao diện ▸ Ngôn ngữ giao diện. App hiện dòng nhắc khởi động lại; tùy chọn được lưu `interface.language = en`. Mở lại bản Release thì toàn bộ menu, màn hình chào, panel Properties/Layers/History, thanh tùy chọn Hand/Brush và thanh trạng thái đều bằng tiếng Anh, không thấy nhãn bị cắt hay chồng nhau (ảnh 27, 28; ảnh 24 là lần chạy trước bằng tham số dòng lệnh). Sau khi kiểm, đã trả về `vi`. Test hosted VI/EN cũng qua. |
| F2 | Đã cài Metal Toolchain 27B47 (người dùng đồng ý). `scripts/check.sh` và `scripts/benchmark.sh` chạy **ngay trong repo**, không cần bản chép. |
| B9/F1 — xóa mô-đun Điều tra | Người dùng chọn xóa hẳn. Đã xóa 13 tệp nguồn (~2.300 dòng) và 3 tệp test, cùng 117 chuỗi `investigation.*` mỗi ngôn ngữ. Phần dùng chung chuyển sang `ImageRegion.swift` (Core), `ImageFiles.swift`, `OCRExecution.swift`, `UtilityError`. Bỏ luôn bản sao snapshot "mốc phân tích" mà mỗi tab từng giữ. **Tương thích dữ liệu:** `.paxis` v2 có liên kết hồ sơ vẫn mở được, liên kết được kiểm rồi bỏ, lưu lại thành v1 (test Core `testLegacyCaseLinkIsReadValidatedAndNeverWritten`). Tệp nằm trong `.paxcase` mở thành bản sao chưa lưu, và không cho ghi vào trong `.paxcase`. Bản thân hồ sơ `.paxcase` không mở được nữa, app chỉ hiện thông báo như bản production trước đó. Khai báo kiểu `.paxcase` được giữ (đổi tên "Legacy Case", vai trò Viewer) để Finder vẫn xem hồ sơ cũ là một gói, tránh bị sửa nhầm bên trong. |

**Kiểm thử cuối, chạy ngay trong repo bằng script của dự án:**

- `scripts/check.sh` (chạy lại sau các sửa 1100×700): Core 25/25; App 255 ca, gồm 245 qua, 10 bỏ qua và **0 lỗi**; 0 cảnh báo constraint; project và localization khớp (753 khóa). Hai ca mới là `testDefaultListHeightFitsItsRowsUntilTheUserDragsTheSplitter` và `testUtilityButtonsFitTheNarrowestPanel`.
  - 10 ca bỏ qua đều là ca có sẵn từ trước: 6 benchmark chỉ chạy khi bật riêng, 1 benchmark mở tệp, 2 ca Telex/IME, 1 ca ảnh chân dung mẫu.
  - Số ca thấp hơn vì đã bỏ các test của mô-đun Điều tra: App 294 → 253 (−41, gồm 2 tệp test điều tra, 7 ca trong `OpenImageCursorTests`, 1 ca trong `PaintLiveTests`); Core 35 → 25 (−11 `InvestigationTests`, +1 ca tệp cũ).
- `scripts/benchmark.sh` (Release): **6/6 benchmark chạy, không bỏ qua**.
- `scripts/build.sh Release`: **BUILD SUCCEEDED** (bước biên dịch kernel Metal chạy bằng toolchain vừa cài).

**Thay đổi chưa commit:** 58 tệp sửa, 16 tệp xóa, 10 mục mới (4 tệp nguồn, 4 tệp test, báo cáo, thư mục bằng chứng); +1 204 / −3 999 dòng trên các tệp đã theo dõi.

## 11. Giới hạn

- Số đo benchmark dùng dữ liệu tổng hợp trên M1 Pro 32 GB và chỉ đo thời gian worker. Độ trễ từ input đến khi hiển thị đo riêng ở mục 10. Nét M1 trải rộng dần, nên một phần thời gian tăng là do vùng bao của nét lớn lên.
- Ảnh chế độ tối của từng tiện ích được chụp headless (ảnh 29–33), canvas Metal hiện trống trong các ảnh này.
- Bảng ảnh đã kiểm với ảnh thật và PDF thật (mục 13); chưa in ra máy in vật lý.
- Đã quan sát ở tiếng Việt và tiếng Anh: trực tiếp với cửa sổ 1201×887 và 1396×987, headless với 1100×700. Panel 420 pt đã chụp và xem (mục 13).
- Độ trễ đo bằng sự kiện tổng hợp do công cụ tự động tạo khi app ở phía trước. Chưa gồm độ trễ phần cứng của chuột/bút và màn hình.

## 12. Build 24 và cài đặt (19/11/2026)

Thực hiện theo [quy tắc bàn giao local](../HUONG_DAN_BUILD.md): kiểm thử → build Release → cài an toàn → xác minh → chỉ giữ một app.

| Bước | Kết quả |
|---|---|
| Số build | `CURRENT_PROJECT_VERSION` 23 → **24**, vì payload thay đổi so với bản đã cài. Không có test nào phụ thuộc số build. |
| Kiểm thử | `scripts/check.sh`: Core 25/25; App 255 ca = 245 PASS / 10 SKIP (có từ trước) / **0 FAIL**; 0 cảnh báo constraint. `scripts/benchmark.sh` 6/6 (cùng mã, chạy trước khi đổi số build). |
| Build | `scripts/build.sh Release` thành công. Bundle 1.0.0 (24), có `Perspective.metallib`, không chứa xctest, strict signature PASS. Cây file `22f5c8a3…`, UUID `B0BF1C24-FB93-349E-868F-DAFAF6E468E2`, 11 tệp, 5.718.768 byte (build 23: 7.044.944 byte, vì đã gỡ mô-đun Điều tra). |
| Cài | Không có process PhotoAxis đang chạy. Sao lưu tạm build 23; hash cây file khớp receipt cũ `2d77bfa5…`. Chép bản 24 vào thư mục staging trong Applications (hash khớp) rồi mới thay. Sau khi thay: version/build 24, strict signature PASS, cây file khớp bản Release, đăng ký LaunchServices. |
| Chạy | Mở từ Applications: màn hình chào tiếng Việt trống, panel mới (ảnh 35); Giới thiệu hiện "Phiên bản 1.0.0 (24)" (ảnh 34). Thoát bình thường; `interface.language` vẫn là `vi`. |
| Dọn | Chỉ dọn sau khi bản mới đã xác minh và chạy được: backup tạm build 23, hai bản trùng Debug/Release trong DerivedData (tổng 28.453.261 byte logic), 5 mục LaunchServices cũ trỏ tới đường dẫn tạm không còn tồn tại. Quét cuối: trên đĩa và trong LaunchServices chỉ còn `/Applications/PhotoAxis.app`. Giữ mã nguồn, Git, tài liệu và log/xcresult/bằng chứng, gồm cả thư mục build lịch sử không chứa app. Không tạo DMG. |

[Receipt cài build 24](bang-chung/DANH-GIA-20261112/local-install-receipt-build24.json). Mã nguồn **chưa commit**, theo yêu cầu người dùng. Bản cài là ad-hoc local, không thay bộ cài public; `releaseReady=false`.

## 13. Bảng ảnh có ảnh thật, PDF thật, panel 420 pt và build 25 (19/11/2026)

Một test tạm (chỉ chạy trong bản chép) thêm 3 ảnh vào Bảng ảnh: ngang 16:10, dọc 2:3, vuông, kèm chú thích tiếng Việt, trong đó có một chú thích dài. Chọn 4 ảnh/trang, đặt tiêu đề và ghi chú. Chụp lại ở panel 300 và 420 pt, sáng/tối, VI/EN, rồi xuất **PDF thật** bằng `PhotoSheetEngine.pdf` và render từng trang ra PNG.

| Kiểm tra | Kết quả |
|---|---|
| PDF | 1 trang A4 (595,28 × 841,89 pt), 2,6 MB. Dấu tiếng Việt đúng, chú thích dài xuống dòng, có số trang "1 / 1". Bản xem trước trong app khớp PDF. |
| **Ảnh xa chú thích (đã sửa)** | Ảnh được căn giữa theo chiều dọc trong ô, còn chú thích neo ở đáy ô. Kết quả: ảnh ngang cách chú thích của nó ≈ 80 pt, trong khi ảnh dọc nằm sát chú thích, trái nguyên tắc gần nhau. `imageRect` giờ vẫn căn giữa theo chiều ngang nhưng **tựa vào đáy vùng ảnh**, nên chú thích luôn cách ảnh ≈ 4 pt và các chú thích cùng hàng nằm trên một dòng (ảnh 36, 37). Không đổi kích thước ảnh, lề, DPI hay chính sách raster/không chữ chọn được của PDF. |
| **Danh sách ảnh (đã sửa)** | Mỗi hàng cao 42 pt nhưng chữ nằm sát trên, khoảng trống không đều. Giờ mỗi hàng có hai dòng căn giữa: tên tệp, rồi đến chú thích (hoặc kích thước px nếu chưa có chú thích) màu phụ. Nhờ vậy xem được chú thích của từng ảnh mà không phải chọn từng hàng. Sửa chú thích thì dòng đó cập nhật ngay (ảnh 37). |
| Panel 420 pt | Workspace và Bảng ảnh cân đối, không chồng lấn hay hở; đường cong dùng đủ chiều rộng (ảnh 38, 39). |
| Test mới | `testPhotoListRowsShowCaptionOrSizeAndFollowCaptionEdits`. Ca `imageRect` trong `UtilityPrivacyTests` kiểm cạnh đáy thay cho tâm. |

**Build 25 và cài đặt:** quy trình như mục 12, `CURRENT_PROJECT_VERSION` 24 → 25.
- `scripts/check.sh`: Core 25/25; App 256 ca = 246 PASS / 10 SKIP / **0 FAIL**; 0 cảnh báo constraint. `scripts/benchmark.sh` 6/6. `scripts/build.sh Release` PASS.
- Cài: sao lưu tạm build 24 (hash khớp receipt 24), staging (hash khớp), thay. Sau khi cài: version/build 25, strict signature PASS, cây file `ee7d8cec…` khớp bản Release, UUID `DC1F381A-C24F-331C-AEFC-45AE48D3DB81`. Mở app: Giới thiệu "Phiên bản 1.0.0 (25)" (ảnh 40); thoát bình thường.
- Dọn sau khi xác minh: backup tạm build 24, hai bản trùng Debug/Release và bản chép QA tạm (27.153.949 byte logic cho 3 app), gỡ đăng ký LaunchServices. Quét cuối: chỉ còn `/Applications/PhotoAxis.app`. [Receipt cài build 25](bang-chung/DANH-GIA-20261112/local-install-receipt-build25.json).

Mã nguồn vẫn **chưa commit**; `releaseReady=false`.
