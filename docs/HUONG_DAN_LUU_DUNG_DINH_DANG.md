# Lưu đúng định dạng đang mở — ViePhoto 1.0.0 (22)

Theo yêu cầu ngày 11/10/2026, **Tệp → Lưu (⌘S)** lưu lại tệp đang mở, ở đúng định dạng ảnh hoặc dự án của tệp đó. Khi muốn đổi tên, vị trí hoặc định dạng, dùng **Tệp → Lưu thành… (⇧⌘S)**.

| Tài liệu đang mở | Lưu/⌘S | Lưu thành… mặc định |
| --- | --- | --- |
| PNG | Ghi lại cùng tệp PNG, giữ vùng trong suốt | PNG |
| JPEG (.jpg, .jpeg, .jpe) | Ghi lại cùng tệp JPEG | JPEG |
| HEIC/HEIF | Ghi lại cùng tệp HEIC/HEIF bằng bộ mã hóa ImageIO | HEIC/HEIF |
| ViePhoto (.viephoto) | Ghi lại dự án, giữ lớp và chỉnh sửa | ViePhoto (.viephoto) |
| Ảnh từ clipboard | Lần đầu chọn tên/vị trí, mặc định PNG | PNG |
| Tài liệu mới | Lần đầu chọn tên/vị trí, mặc định .viephoto | ViePhoto (.viephoto) |

Ứng dụng nhận định dạng ảnh từ nội dung ImageIO, không chỉ từ phần mở rộng. Ví dụ tệp mang tên `.png` nhưng chứa JPEG vẫn được lưu dưới dạng JPEG ở chính đường dẫn đó; dùng Lưu thành nếu muốn tên và định dạng khớp nhau.

## Cách sử dụng

1. Mở ảnh, thực hiện chỉnh sửa và chốt thao tác đang xem trước. Nhấn **⌘S** để ghi kết quả vào tệp đang mở. Dấu chưa lưu biến mất khi phiên bản đó đã ghi thành công.
2. Muốn có bản sao: nhấn **⇧⌘S**, chọn định dạng trong mục **Định dạng**, đặt tên/vị trí rồi Lưu. Tài liệu chuyển sang đường dẫn và định dạng vừa chọn; các lần ⌘S sau tiếp tục ghi vào bản này. Hủy hộp thoại giữ nguyên đích lưu trước đó.
3. Muốn giữ các lớp, mặt nạ và tham số chỉnh ảnh để chỉnh lại sau khi đóng app: chọn **ViePhoto (.viephoto)** trong Lưu thành. Tên tab và tiêu đề cửa sổ đều cập nhật theo tên tệp vừa lưu.

PNG/JPEG/HEIC là ảnh đã tổng hợp từ toàn bộ canvas. Các lớp vẫn sửa được trong phiên đang mở, nhưng khi mở lại tệp ảnh chỉ còn ảnh tổng hợp. `.viephoto` giữ dữ liệu chỉnh sửa và nguồn nhúng. Lưu ảnh không đổi nguồn nhúng trong tài liệu đang mở hoặc xóa lịch sử Undo; Undo sau Lưu sẽ đưa tài liệu về trạng thái chưa lưu nếu khác phiên bản đã ghi.

**⌘S trên ảnh đã có chỉnh sửa sẽ ghi đè ảnh đang mở.** Khi cần giữ bản gốc trên đĩa, dùng Lưu thành trước. Đây là thay đổi đã được người dùng yêu cầu so với baseline chỉ ghi dự án `.viephoto`; nguồn nhúng trong dự án vẫn được giữ nguyên byte.

## Chất lượng và lưu an toàn

- Lưu ảnh dùng kích thước canvas và PPI hiện tại, không lấy kích thước thu nhỏ của preview. PNG giữ alpha; JPEG dùng nền trắng tại vùng trong suốt. HEIC hỗ trợ alpha trong đầu ra đã kiểm trên máy hiện tại.
- JPEG/HEIC dùng chất lượng nén trong **Cài đặt → Tệp & Phục hồi → Chất lượng JPEG** (mặc định 90%; giá trị này cũng được dùng khi Lưu HEIC). Đây là định dạng nén mất dữ liệu. ⌘S khi tệp hiện có không đổi sẽ không mã hóa lại, tránh nén JPEG thêm lần không cần thiết.
- Đầu ra theo pipeline hiện có: sRGB 8-bit, hướng ảnh chuẩn hóa và PPI; không sao chép GPS/EXIF nguồn. Ảnh HEIF được lưu bằng bộ mã hóa HEIC, không cam kết giữ codec/profiles/HDR metadata của tệp nguồn.
- Ảnh quá lớn chỉ được thu nhỏ khi người dùng đồng ý lúc mở. Tài liệu này vẫn mang trạng thái chưa lưu để ⌘S ghi được kích thước đã thu nhỏ.
- Ghi qua tệp tạm rồi thay thế atomically. Nếu không có quyền ghi, mã hóa lỗi hoặc thao tác bị hủy trước commit, tệp cũ được giữ và tài liệu vẫn chưa lưu.
- Ứng dụng kiểm tra kích thước/inode/thời gian sửa của tệp trước khi lưu và trước khi thay thế. Nếu phát hiện tệp bị thay đổi bên ngoài, nó từ chối ghi đè; dùng Lưu thành sang một tệp khác hoặc mở lại phiên bản ngoài. Đây là dấu revision của hệ thống tệp, không phải so sánh hash toàn bộ nội dung hay khóa liên tiến trình.
- Lưu thành không được ghi đè tệp đang mở ở tab khác. Tệp chỉ đọc và định dạng không hỗ trợ sẽ có thông báo lỗi. Mở lại một tệp đã mở chọn tab hiện có; đặt/chèn ảnh vào tài liệu không đổi đích lưu của tài liệu đó.

Các định dạng hỗ trợ trong luồng này là PNG, JPEG, HEIC/HEIF và `.viephoto`. PDF là đầu ra của Bảng ảnh/In; không phải định dạng tài liệu chỉnh sửa để ⌘S ghi lại. Không bổ sung PSD, TIFF hoặc RAW. Tài liệu khôi phục vẫn cần chọn đích lưu; không tự khẳng định đã khôi phục đường dẫn nguồn.

[Báo cáo kiểm thử](bao-cao/LUU_DUNG_DINH_DANG_2026-10-11.md) · [Tiến độ](TIEN_DO_TRIEN_KHAI.md).
