# Gỡ tính năng ít dùng — build 31, 30/11/2026

Người dùng yêu cầu liệt kê các tính năng ít cần thiết, không thường dùng, rồi duyệt để loại bỏ hoàn toàn. Danh sách đề xuất chia ba nhóm:

- **A:** nên bỏ;
- **B:** cân nhắc;
- **C:** giữ.

Người dùng duyệt **A1, A4, A5, A6, A7, A8, A9 và B6**. Các mục còn lại giữ nguyên, trong đó có:

- A2 Xử lý bản scan một trang;
- A3 Mặt nạ lớp;
- toàn bộ nhóm B trừ B6.

## Đã gỡ

| Mã | Tính năng | Đã xóa | Tương thích |
|---|---|---|---|
| A1 | **Xử lý scan hàng loạt** (Ảnh › Xử lý scan hàng loạt…) | Mục menu; `ScanBatchStore` (xuất thư mục PNG, dự án, PDF và manifest); nhánh hàng loạt trong `ScanController` (danh sách trang, lên/xuống, tự nhận diện từng trang); `ScanDetector.analyze`; lỗi `tooManyFiles`; 12 chuỗi VI/EN; test xuất lô. | Scan một trang giữ nguyên. Các kiểm tra của test cũ còn áp dụng (cỡ tùy chỉnh sai thì không áp dụng được; sửa chữ ở cửa sổ khác không làm mất xem trước) chuyển sang test scan một trang. |
| A4 | **Thiết lập đã lưu** và **Sao chép/Dán chỉnh ảnh** | Menu thiết lập, nút sao chép/dán, kiểu `AdjustmentPreset`, các khóa lưu `adjustment.presets.v1` / `adjustment.copy.v1`, 6 chuỗi. | Các khóa cũ còn trong cài đặt máy sẽ không được đọc nữa. Không ảnh hưởng tệp dự án. |
| A5 | **Lấy mẫu giấy/vùng xám** | Nút trong nhóm Đường cong, chế độ lấy mẫu của công cụ Lấy mẫu màu, `applyNeutralSample`, phím Esc hủy lấy mẫu, 2 chuỗi, test. | Nhiệt độ màu và Sắc xanh/lục vẫn dùng để cân bằng trắng. Công cụ Lấy mẫu màu chỉ còn lấy màu vẽ. |
| A6 | **Menu "Văn bản"** (Sửa văn bản, Phông chữ…, Cỡ chữ…) | Cả menu và hàm `editType`. | Sửa chữ bằng bấm đúp hoặc nút "Sửa văn bản" trong bảng Thuộc tính (giữ chuỗi `type.edit` và `type.size` vì bảng này dùng). |
| A7 | **Mục "Khôi phục tài liệu…"** luôn bị mờ | Mục menu, chuỗi, nhánh "chưa khả dụng" trong hàm dựng menu. | Khôi phục tự động khi mở app giữ nguyên. |
| A8 | **Trang Cài đặt › Hiệu năng** (Tự động / Ưu tiên độ mượt) | Mục trong Cài đặt, kiểu `PreviewPreference`, khóa `canvas.previewPreference.v1`, 5 chuỗi. Đánh lại số chuỗi mô tả trang (trang Phím tắt từ 6 thành 5). | Canvas luôn dùng chế độ "Tự động": lúc kéo vẽ tối đa 1 pixel thiết bị trên 1 điểm, khi dừng thì đủ độ phân giải. Xuất và In không đổi. |
| A9 | **Nhận diện hồ sơ `.paxcase` cũ** | Kiểu tài liệu và khai báo UTI trong Info.plist; biến `VIEPHOTO_LEGACY_CASE_UTI`; thông báo khi mở `.paxcase`; chặn ghi vào trong `.paxcase`; mở dự án trong `.paxcase` thành bản sao chưa lưu; lỗi `protectedDestination` và 2 chuỗi; kiểm tra UTI cũ (đã sai từ khi đổi tên) trong `scripts/distribution.py`; test. | Tệp `.paxis` và `.viephoto` vẫn mở bình thường, kể cả `.paxis` bản 2 có liên kết hồ sơ. `.paxcase` giờ chỉ là thư mục thường với macOS. |
| B6 | **Làm nét nâng cao** (Bán kính, Ngưỡng) | Hai thanh trượt, hai trường trong `ImageAdjustments` và trong `ImageAdjustmentField`, 2 chuỗi. Nhóm "Chi tiết" chỉ còn **Mức làm nét**. | Bán kính cố định 1 px, ngưỡng 0, đúng giá trị mặc định cũ. Tệp cũ có bán kính/ngưỡng khác vẫn mở được (khóa bị bỏ qua) nhưng làm nét theo giá trị cố định. Đã thêm test đọc tệp cũ. |

## Tài liệu đã cập nhật

- `HUONG_DAN_SCAN.md`: bỏ phần Nhiều trang, ghi chú build 31; bỏ đoạn `.paxcase`.
- `HUONG_DAN_CONG_CU_CO_BAN.md`: bỏ "Dùng lại thiết lập".
- `HUONG_DAN_CONG_CU_THIET_YEU.md`: bỏ Lấy mẫu vùng xám; làm nét còn một thanh.
- `HUONG_DAN_CAI_DAT.md`: bỏ hàng Hiệu năng.
- Các tài liệu lịch sử (Điều tra, đặc tả cũ) giữ nguyên như lúc viết.

## Kiểm tra và cài

- **Test:**
  - `check.sh`: Core 27/27; App 261 ca = 251 PASS / 10 SKIP / 0 FAIL; 0 cảnh báo constraint.
  - `benchmark.sh`: 6/6 ca Release.
  - Công cụ phát hành: 18/18.
  - Chuỗi: 753 khóa VI/EN khớp nhau.
- **Mã nguồn:**
  - Test đã gỡ cùng tính năng: xuất lô scan; thiết lập đã lưu (giữ phần áp dụng chỉnh ảnh, Undo, khóa lớp và màu gần đây); lấy mẫu vùng xám; mở dự án trong `.paxcase`; so sánh hai chế độ xem trước.
  - Test mới: scan một trang với cỡ tùy chỉnh sai; đọc tệp cũ có bán kính và ngưỡng làm nét; tỷ lệ xem trước khi thao tác.
  - Gói app nhỏ hơn: 6.248.544 → 6.058.395 byte.
- **Cài:**
  - **ViePhoto 1.0.0 (31)** tại `/Applications/ViePhoto.app`, thay build 30: sao lưu tạm → staging → thay.
  - Cây file khớp bản Release (`f27bd8c3…`); chữ ký strict hợp lệ.
- **Trên app thật:**
  - Thanh menu không còn "Văn bản"; menu Tệp không còn "Khôi phục tài liệu…"; menu Ảnh không còn scan hàng loạt.
  - Bảng Thuộc tính không còn thiết lập đã lưu, sao chép/dán và lấy mẫu vùng xám; nhóm Chi tiết chỉ còn Mức làm nét.
  - Cài đặt còn 6 mục; trang Phím tắt vẫn hiện đúng mô tả sau khi đánh lại số.
  - Ảnh thử đã đóng và xóa; mục của nó đã gỡ khỏi "Gần đây"; tệp gần đây của người dùng giữ nguyên.
- **Dọn:** đã xóa backup tạm build 30 và các bản Debug/Release trùng. Quét cuối chỉ còn `/Applications/ViePhoto.app`.
- [Ảnh bằng chứng](bang-chung/GO-TINH-NANG-20261130/) · [Receipt cài 31](bang-chung/GO-TINH-NANG-20261130/local-install-receipt-build31.json).
- Ad-hoc local, `releaseReady=false`, chưa push.
