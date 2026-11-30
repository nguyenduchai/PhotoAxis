# Xử lý bản scan tài liệu

Có từ bản phát triển ViePhoto1.0.0(4). [Đặc tả/phạm vi](DAC_TA_SCAN.md), [báo cáo kiểm chứng](bao-cao/SCAN_2026-10-03.md). Ứng dụng giữ nguồn nhúng; kết quả làm đẹp là tham số và hình học của bản làm việc.

## Một trang

1. Mở ảnh, chọn layer ảnh không khóa; vào **Ảnh → Xử lý bản scan…** (English: **Image → Document Scan…**).
2. **Phát hiện trang** tìm bốn góc, viền cam biểu diễn vùng giữ. Rà soát trước Apply. Nếu biên sai, xóa vùng hoặc Cancel, dùng Perspective Crop đặt góc thủ công rồi mở Scan lại.
3. **Căn thẳng chữ** tìm hướng dòng; có thể nhập góc±15°. Ảnh trắng/thiếu dòng sẽ báo không tìm thấy. Sau nắn phối cảnh thường không cần thêm góc.
4. Chọn **Màu / Thang xám / Đen trắng**. Tăng làm trắng giấy để giảm bóng và ám màu; giảm nhiễu và độ nét dùng vừa phải. Với đen trắng, tăng ngưỡng giữ nhiều nét mực hơn; thay vùng nền cục bộ rồi kiểm chữ mảnh/chữ ký/con dấu.
5. Chỉnh **Cong ngang / Cong dọc** bằng mắt để căn dòng cong của trang sách. Mô hình này sửa dạng bow theo hai trục, chưa tự sửa mọi trang sách3D/nếp gấp. Kiểm chú thích trên layer khác sau chỉnh cong.
6. Chọn Original/A4dọc/A4ngang/Letter hoặc pixel tự nhập, PPI36–1200. Nội dung được fit giữ tỷ lệ và căn giữa; viền trống trong project là alpha. Khi Export PNG cần giấy trắng, tắt transparency; JPEG có nền trắng mặc định. Kích thước/PPI không bổ sung chi tiết đã thiếu từ ảnh chụp.
7. Từ build6, kết quả **tự cập nhật** sau mỗi thay đổi, không cần nút Xem trước; **Áp dụng** chỉ bật khi candidate hợp lệ. Một Apply tạo một bước Undo/Redo; Cancel bỏ bản nháp. Save `.viephoto` giữ nguồn và tham số để mở/chỉnh tiếp trên build4 trở lên.

## Nhiều trang

Từ build 31 (30/11/2026), **Xử lý scan hàng loạt** đã bỏ theo yêu cầu người dùng vì ít dùng. Xử lý từng trang bằng **Ảnh → Xử lý bản scan…**, rồi Xuất hoặc dùng Bảng ảnh khi cần ghép nhiều trang.

## Bảo toàn và chia sẻ

`.viephoto` giữ byte nguồn, có thể chứa GPS và pixel đã crop. Crop/làm trắng không xóa dữ liệu nguồn nhúng. Không chia sẻ project như bản đã loại dữ liệu riêng tư; dùng Làm mờ/che rồi Xuất khi cần.

File không Scan vẫn schema1/2; file có Scan là schema3. Build3 trở về trước từ chối schema3 để tránh mất hiệu ứng khi mở/lưu. Undo History không lưu qua lần mở lại; metadata Scan vẫn được giữ.
