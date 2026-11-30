# Rà kích thước, khoảng cách và chữ bị cắt — 20/11/2026

Người dùng yêu cầu: kiểm tra lại kích thước và khoảng cách của nút, icon, tiêu đề tệp sao cho rộng rãi, cân đối, không quá sát nhau và không bị cắt chữ.

## Cách kiểm: test quét bố cục tự động

Thêm `LayoutQualityTests.testNoClippedTextOrCrowdedControlsAcrossTheWorkspace`. Test chạy trên cửa sổ thật, ở cả hai ngôn ngữ VI/EN và hai cỡ cửa sổ 1100×700 (tối thiểu) và 1280×800 (mặc định). Phạm vi quét:

- Trang chủ.
- Không gian làm việc khi có tài liệu, với 6 công cụ chính: Bàn tay, Cọ, Di chuyển, Vùng chọn chữ nhật, Cắt xén, Văn bản.
- Cả 4 trang của bảng phải: Thuộc tính, OCR, Bảng ảnh, Làm mờ/che.
- Cửa sổ Cài đặt: 7 mục, cỡ 800×560 (tối thiểu) và 944×700.

Test báo hai loại lỗi:

1. **Chữ bị cắt:** nhãn, nút hoặc menu một dòng cần rộng hơn chỗ mà control dành cho chữ (so `attributedStringValue.size()` với `titleRect(forBounds:)`).
2. **Chồng nhau / sát nhau:** hai control cùng cấp chồng lên nhau, hoặc đứng cạnh nhau cách dưới 4 pt. Các lớp chồng cố ý không tính:
   - control nằm trong thẻ của nó;
   - hai ô màu trước/sau;
   - tay kéo đổi cỡ trên mép bảng phải.

**Lần chạy đầu tìm 70 lỗi; sau khi sửa còn 0.**

## Lỗi tìm được và cách sửa

| Chỗ | Trước | Sau |
|---|---|---|
| Thẻ "Tạo nhanh" ở 1100 pt | Chữ bị cắt: "Landscape 16:9" (cần 100/81 pt), "2480 × 3508 px", "Width × height, PPI, fill" | Lề hai bên 48 → 32 pt; cột "Bắt đầu" co giãn 300–380 pt (30 % bề rộng) thay vì cố định 380 pt; thẻ cách nhau 12 pt, lề trong 12 pt. Chuỗi "Tùy chỉnh": "Cỡ, PPI, nền" / "Size, PPI, fill". |
| Thẻ "Tiện ích" | "Remove backdrop, crop to size" cần 162/110 pt; "Bảo mật vùng nhạy cảm", "Tách nền, cắt cỡ chuẩn" bị cắt | Nhờ cột trái co giãn nên thẻ rộng hơn; chuỗi EN ngắn lại: "Backdrop and ID crop". |
| Cột "Bắt đầu" | Dòng giới thiệu, "Dán ảnh từ bộ nhớ tạm" và dòng bảo mật bị cắt ở 1100 pt | Lề trong 28 → 22 pt khi cột hẹp hơn 340 pt. Dòng giới thiệu và dòng bảo mật được xuống tối đa 2 dòng, logo và tên tự căn lại. Chuỗi ngắn hơn: "Dán từ bộ nhớ tạm" / "Paste from clipboard", "Xử lý trên máy — không gửi ảnh lên mạng". |
| Nút Cài đặt / Phím tắt ở góc trang chủ | Hai nút 38 pt chạm nhau (x 4 và 42) | Cách nhau 8 pt; viên kính 84 → 92 pt. |
| Hoàn tác / Làm lại | Chạm nhau | Cách nhau 8 pt; viên kính 84 → 92 pt. |
| Thanh trạng thái − 104 % + | Ba phần tử dính liền (0 pt) | Cách nhau 4 pt mỗi bên. |
| Nút chọn trang trên bảng phải | Cách nhau 2 pt | Cách nhau 4 pt. |
| Hàng nút lớp (thêm, đổi tên, lên, xuống, nhân bản, xóa) | Nút 28 pt, bước 30 pt (cách 2 pt) | Nút 30 × 28 pt bo 8 pt, bước 36 pt (cách 6 pt). |
| Hàng lớp | Mắt cách thumbnail 3 pt; tên chạm biểu tượng khóa | Mắt → thumbnail 6 pt, thumbnail → mặt nạ 6 pt, chữ cách thumbnail 8 pt, tên dừng trước khóa 8 pt. |
| Hàng Điều chỉnh (nhãn, ô số, đơn vị) | Ô số cách đơn vị 3 pt | Cách 6 pt; đơn vị rộng 22 pt; nhãn chừa 94 pt. |
| Gợi ý của Cọ/Tẩy | Câu hướng dẫn dài, một dòng, bị cắt trong thanh tùy chọn | Thanh chỉ hiện thông báo cần chú ý (không vẽ được, không tẩy được), tối đa 2 dòng trong 360 pt. Hướng dẫn mặc định chuyển vào tooltip. |
| Danh mục Cài đặt (thấy khi xem app thật) | Icon sát mép và sát chữ; chữ không thẳng hàng vì mỗi icon rộng khác nhau | Icon đặt trong cột cố định 36 pt: cách mép 10 pt, cách chữ khoảng 8 pt, mọi tiêu đề thẳng một hàng; nền chọn bo 8 pt. |

## Tên tệp dài bị tràn (người dùng báo thêm)

Khi mở tệp có tên dài, tên hiển thị bị tràn và trông xấu.

- **Tab:** tên được căn giữa trên cả viên tab, nên chữ chạy xuống dưới nút ×.
  - **Sửa:** nút tab không tự vẽ chữ nữa. Một nhãn riêng nằm từ mép trái (12 pt) đến trước nút × (cách 6 pt), rút gọn **ở giữa** để giữ đuôi tệp, ví dụ "Ảnh chụp m…duyệt (2).png".
  - Nhãn không nhận chuột, nên bấm vào chữ vẫn chọn tab. Tab đang chọn dùng chữ đậm vừa. Tooltip và nhãn trợ năng giữ tên đầy đủ.
- **Viên tiêu đề góc trái:** tên bị cắt ở cuối nên mất đuôi tệp.
  - **Sửa:** rút gọn ở giữa, ví dụ "Ảnh chụp màn hìn…đã duyệt (2).png". Viên vẫn rộng tối đa 280 pt và không lấn sang thanh tùy chọn công cụ. Tooltip hiện đường dẫn đầy đủ.
- **Thẻ "Gần đây"** đã rút gọn ở giữa từ trước; kiểm lại trên app thật vẫn đúng.
- **Test mới:** `testLongFileNameStaysInsideTabAndTitle` dùng tên 88 ký tự tiếng Việt. Test kiểm:
  - nhãn tab dừng trước nút × ít nhất 4 pt;
  - cả tab và tiêu đề rút gọn ở giữa;
  - viên tiêu đề không quá 280 pt và không chạm thanh tùy chọn;
  - tooltip hiện tên đầy đủ.

## Kiểm trên app thật

Bản Debug, cửa sổ 1280×800, tiếng Việt:

- **Trang chủ:** thẻ đủ chữ; dòng bảo mật một dòng; nút góc cách nhau.
- **Tài liệu 1080 × 1080:** hoàn tác/làm lại, nhóm zoom, nút trang và hàng nút lớp cách đều.
- **Cài đặt:** icon và chữ thẳng hàng.

- **Ảnh PNG tên 88 ký tự:** tab và tiêu đề rút gọn ở giữa, giữ ".png"; thẻ "Gần đây" cũng vậy.

Sau khi kiểm:

- Tài liệu thử đã đóng, không lưu.
- Ảnh thử đã xóa. Mục của nó đã gỡ khỏi "Gần đây" bằng cách bấm thẻ tệp đã mất; tệp gần đây của người dùng được giữ nguyên.
- Theme và ngôn ngữ không bị đổi.

## Kết quả

- **Kiểm tra (20/11/2026, build 30):**
  - `check.sh`: Core 27/27; App 264 ca = 253 PASS / 11 SKIP / 0 FAIL; 0 cảnh báo constraint.
  - `benchmark.sh`: 6/6 ca Release, không ca nào bị bỏ qua.
  - Quét bố cục: 0 lỗi.
- **Cài:**
  - **ViePhoto 1.0.0 (30)** tại `/Applications/ViePhoto.app`, thay build 28: sao lưu tạm → staging → thay.
  - Cây file khớp bản Release (`0d409bab…`); chữ ký strict hợp lệ.
  - Mở từ Applications: trang chủ hiện "ViePhoto 1.0.0 (30)", thoát bình thường.
- **Dọn bản cũ:**
  - Đã xóa:
    - backup tạm build 28;
    - `/Applications/PhotoAxis.app` (build 26);
    - các app Debug/Release trùng;
    - thư mục build cũ `~/Library/Developer/PhotoAxisBuilds` (khoảng 16 GB, người dùng đã đồng ý);
    - cache `local.photoaxis.development`.
  - Đã gỡ các mục LaunchServices cũ. Quét cuối chỉ còn `/Applications/ViePhoto.app`.
- [Receipt cài 30](bang-chung/BO-CUC-20261120/local-install-receipt-build30.json).
- Build 27 (trang chủ) và 28 (đổi tên) là các bản cài trung gian trong cùng đợt; build 30 gồm cả hai thay đổi đó.
- Ad-hoc local, `releaseReady=false`, chưa push.

Ảnh bằng chứng trong [BO-CUC-20261120](bang-chung/BO-CUC-20261120/): trang chủ build 30, không gian với tên tệp dài, tab và tiêu đề phóng to, cửa sổ Cài đặt, khoảng cách các nút trong không gian.
