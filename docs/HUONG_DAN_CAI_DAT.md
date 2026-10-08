# Cài đặt PhotoAxis — build 19

Mở **PhotoAxis → Cài đặt…** bằng **⌘,**. Tìm kiếm nằm trên sidebar; có thể gõ tiếng Việt không dấu hoặc tiếng Anh, ví dụ `phuc hoi` / `recovery`. Xóa từ khóa để quay về nhóm đang chọn. Các giá trị hợp lệ tự lưu; **Đóng** đóng cửa sổ. **Đặt lại nhóm hiện tại** chỉ khôi phục các lựa chọn trong nhóm đang xem, không xóa tài liệu hoặc bản khôi phục.

| Nhóm | Tùy chọn và tác dụng |
|---|---|
| Giao diện | **Theo hệ thống / Tối / Sáng**, áp dụng ngay. Ngôn ngữ Theo hệ thống / Tiếng Việt / English cần mở lại ứng dụng. Gợi ý công cụ bật/tắt ngay; tên dùng cho trợ năng vẫn giữ. |
| Không gian | Độ rộng bảng 260–420 pt, công cụ một/hai cột, hiện bảng phải, thước px/mm/cm/in, nền vùng ảnh tối/vừa/sáng, lưới trong suốt và kích thước ô. Nền vùng ảnh độc lập với theme. |
| Công cụ | Vòng kích thước cọ áp dụng ngay. Mặc định cỡ cọ 1–1000 px, độ cứng/độ đậm 0–100%, Clone Stamp giữ độ lệch áp dụng khi tạo/mở tab tiếp theo. |
| Tệp & Phục hồi | Bản khôi phục mỗi 10/30/60 giây. Zoom ban đầu **Vừa cửa sổ / 100%** chỉ dùng khi mở/tạo tab tiếp theo, giữ zoom của tab hiện tại. |
| Xuất & In | PNG/JPEG, chất lượng JPEG 1–100, giữ tỷ lệ. Giấy A4/Letter/ảnh 4×6 inch, chiều giấy, lề 0–50 mm, khoảng cách 0–20 mm dùng cho hộp thoại In mới. |
| Hiệu năng | **Tự động / Ưu tiên độ mượt**. Ưu tiên độ mượt giảm độ phân giải preview trong lúc thao tác; khi ngừng, preview được hoàn thiện ở chất lượng đầy đủ. Xuất/In giữ chất lượng đầy đủ. |
| Phím tắt | Tra cứu tổ hợp lấy từ menu ứng dụng; có thể tìm tên thao tác. Chưa hỗ trợ gán lại phím. Các tác vụ hệ thống Fn/Globe không được liệt kê thành phím chữ sai. |

Màn hình mới mở dùng nền đồ họa native: tông than xanh khi tối, nền sáng khi sáng, và tự theo macOS khi chọn Theo hệ thống. Nền này chỉ xuất hiện khi chưa mở tài liệu, không thành một lớp và không đi vào ảnh xuất/in.

Cài đặt hiển thị không thay đổi model, nguồn ảnh hoặc lịch sử. Đơn vị mm/cm/in trên thước biểu thị kích thước in theo PPI của tài liệu.

Bảo vệ khôi phục luôn bật. Chu kỳ mới bắt đầu từ lượt chờ tiếp theo; bản khôi phục chỉ chứa chỉnh sửa đã chốt, không ghi đè ảnh gốc. **Lưu** vẫn là cách lưu dự án chính thức.

Mặc định xuất điền hộp thoại **Tệp → Xuất ảnh…** (**⌥⇧⌘S**); mặc định In điền **Tệp → In…** (**⌘P**). Vẫn có thể chỉnh trước từng lần xuất/in. Ảnh thẻ có PPI và kích thước nhỏ tiếp tục được đề xuất In theo kích thước thực. Không lưu máy in hoặc tự gửi lệnh in. Bảng ảnh sử dụng bố cục giấy của bảng ảnh đang xem.

PNG hỗ trợ alpha và không dùng chất lượng JPEG. Khi tắt lưới trong suốt, tùy chọn cỡ ô không hoạt động. Nhập số sai sẽ hiện hướng dẫn và giữ giá trị hợp lệ đã lưu; các trường hợp lệ khác vẫn lưu độc lập.

Xem [báo cáo triển khai và kiểm thử build 19](bao-cao/CAI_DAT_NEN_MO_DAU_2026-10-08.md), [hướng dẫn In](HUONG_DAN_IN.md), [OCR, Bảng ảnh và Làm mờ/che](HUONG_DAN_OCR_BANG_ANH_BAO_MAT.md).
