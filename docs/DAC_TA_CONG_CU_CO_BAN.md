# Công cụ cơ bản và workspace — phần mở rộng đã duyệt, build 13

Yêu cầu ngày 06/10/2026: thực hiện khuyến nghị sau khi người dùng đã xem và duyệt thiết kế. Phần mở rộng này bổ sung cho đặc tả 1.0-draft.3, không tuyên bố hoàn thành qualification/public stable của baseline.

| Mã | Phạm vi phải triển khai và kiểm chứng |
|---|---|
| C01 | Tẩy E trên lớp Paint hiện, không khóa, cùng canvas và chưa biến đổi; kích thước, độ cứng, opacity liên tục, vòng cọ; destination-out chỉ trong lớp vẽ; thả tạo một Undo, Escape hủy. Không tạo lớp tẩy rỗng khi chọn ảnh/text/shape. |
| C02 | Levels cho lớp ảnh: black 0–254, white 1–255, black < white, gamma 0,1–10; công thức trên sRGB mã hóa sau các chỉnh ảnh có sẵn, giữ alpha. Preview liên tục, bật/tắt so sánh trước/sau, reset và Undo. Histogram độ sáng **nguồn** (không thay theo Levels), mẫu cạnh tối đa 512px, worker riêng dùng chung CIContext. |
| C03 | Smart Guides bắt cạnh/tâm lớp vào cạnh/tâm canvas, ngưỡng 6pt đổi đúng qua zoom/backing scale; giữ Option để tạm bỏ bắt. Đường hồng hiện lúc bắt và biến mất khi kết thúc; checkbox bật/tắt. Căn trái/phải/trên/dưới và nút tâm với một Undo. Chỉ một lớp đang chọn. |
| C04 | Sao chép/dán toàn bộ chỉnh ảnh (gồm Levels và enabled) giữa lớp ảnh; preset có tên, tối đa 20, tên duy nhất 1–64 ký tự, lưu/xóa qua giao diện và tồn tại sau khởi động lại. Chỉ lưu tham số, không ảnh, transform, nguồn hay dữ liệu OCR. Layer khóa không dán được. |
| C05 | Xuất nhanh từ options bar: Web JPEG cạnh dài ≤2048px, quality85, không phóng to; PNG kích thước hiện tại/alpha; PNG in300PPI giữ nguyên pixel. Sheet cho xem kích thước/định dạng/PPI, chọn nơi lưu rồi dùng pipeline xuất nền hiện có. Sửa thủ công trở về Tùy chỉnh. |
| C06 | Vùng chọn M chữ nhật, Shift+M elip; Shift cân đối, ⌘D bỏ chọn. Vùng chọn thuộc tab và tọa độ canvas, pan/zoom không thay nó. Giới hạn Brush/Clone/Tẩy; clip hình học được ghi riêng vào từng nét để bỏ chọn/lưu/mở/Undo không làm nét tràn. Vùng chọn hiện hành là UI tạm thời, không là một lệnh Undo riêng; thay kích thước canvas xóa vùng chọn. |
| C07 | Eyedropper vùng1×1/3×3/5×5; trung bình sRGB premultiplied theo alpha, cắt mẫu ở cạnh canvas. Tối đa8 màu gần đây tồn tại qua khởi động lại, không ghi lại preferences khi chỉ pan/zoom. |
| C08 | Cập nhật theo yêu cầu 06/10/2026: hợp nhất thành một workspace, bỏ lựa chọn Tập trung/Đầy đủ. Thuộc tính/Lớp/Lịch sử chung một vùng; chuyển tab không đổi model/Undo. Nút thu gọn luôn hiện ở đầu bảng trong mọi trang; chiều rộng/thu gọn vẫn lưu như cũ. Bỏ dùng cờ bố cục cũ, không reset các cài đặt khác. Giữ công cụ, OCR/Bảng ảnh/Làm mờ–che, Tối/Sáng/Theo hệ thống và chế độ tràn options khi cửa sổ hẹp. |
| C09 | Schema5 cho Levels không trung tính hoặc nét erase/selection, đọc1–4; schema thấp không được chứa tính năng mới. Nguồn nhúng giữ nguyên byte. Kiểm pixel, persistence, Undo/recovery, native layout và regression hiện có. |

Tẩy trên lớp ảnh gốc, masks, healing, chọn nhiều lớp/distribute, RGB-channel Levels/Curves, magic wand/lasso và pressure/tablet vẫn ngoài phần này. Lớp Paint đã Move/Crop/Perspective/scale phải được trả về hệ canvas gốc trước khi tẩy; UI giải thích hạn chế, không giả thành công hoặc tự tạo lớp mới. Brush vẫn có hành vi tạo lớp Paint canvas mới khi lớp chọn không tương thích.

Không dùng prototype HTML làm bằng chứng native, không tăng releaseReady vì các công cụ được build. Build/test/benchmark và giới hạn máy kiểm chứng được ghi trong báo cáo riêng.
