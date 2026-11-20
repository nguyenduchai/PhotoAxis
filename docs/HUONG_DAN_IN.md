# In ảnh, ảnh thẻ và bảng ảnh

## In tài liệu đang mở

1. Mở ảnh hoặc `.viephoto`, chốt các chỉnh sửa muốn đưa lên giấy. Chọn **Tệp → In…** hoặc **⌘P**. Ngoài trang Bảng ảnh, lệnh này lấy toàn bộ canvas và các lớp đang nhìn thấy.
2. Chọn **Khổ giấy**, **Chiều giấy**. Preview tự đổi theo các tùy chọn; nền trong suốt lên giấy trắng. Nét đứt chỉ chỉ vùng in và không xuất lên giấy/PDF.
3. Dùng **Vừa vùng in** để in ảnh thông thường; hoặc **Kích thước thực (PPI)** để giữ kích thước cm từ pixel/PPI. **Chiều rộng tùy chọn** cho nhập cm; chiều cao đi theo tỷ lệ, không bóp méo ảnh.
4. **Ảnh trên trang** xếp nhiều bản của cùng ảnh; **Lề tối thiểu**, **Khoảng cách** và **Dấu cắt ngoài góc ảnh** giúp cắt ảnh thẻ. Nếu bật dấu cắt cho nhiều ảnh và nhập khoảng cách nhỏ, ứng dụng chừa tối thiểu khoảng 3,53 mm để dấu không chồng nhau; summary hiển thị khoảng cách thực. Nếu không vừa, ứng dụng báo lỗi và khóa xuất/in; giảm số ảnh, lề hoặc đổi giấy. Kích thước thực không bị tự thu nhỏ.
5. **Lưu PDF…** để kiểm tra/chia sẻ bản in; hoặc **Chọn máy in…**, chọn printer và **số bản giấy** trong hộp thoại macOS rồi In. Số bản giấy nhân toàn bộ trang bố trí. Khổ và lề máy in cuối được kiểm lại trước gửi job. Giữ **1 trang/tờ** và **100%** trong phần Bố cục/Xử lý giấy của macOS, vì ViePhoto đã xếp nhiều ảnh; app sẽ báo và chưa gửi job nếu có N-up/scale thêm.

## Ảnh thẻ 3×4 / 4×6

Tạo tài liệu ảnh thẻ từ trang **Ảnh thẻ**, căn đầu/vai bằng công cụ Di chuyển rồi ⌘P. Preset354×472 hoặc472×709px ở300PPI bắt đầu tại **Kích thước thực (PPI)**; số cm gần3×4/4×6 do raster dùng pixel nguyên. Có thể chọn chiều rộng3 hoặc4cm nếu cần chiều rộng chính xác theo bố trí. Xếp thử8ảnh/trangA4 với lề10mm, khoảng cách3mm; preview và kiểm tra vùng in quyết định số ảnh có thể chứa. Có thể bật dấu cắt.

Không chọn Vừa vùng in cho ảnh thẻ cần kích thước cố định. Khi mở PDF trong phần mềm khác để in, chọn100%/Actual Size; Fit/Scale ở phần mềm đó sẽ thay đổi kích thước. Đo một bản trên giấy thật trước in số lượng lớn, vì driver/máy in có thể có sai số.

## In bảng ảnh

Vào **Bảng ảnh**, thêm ảnh, sắp xếp, viết chú thích và chọn số ảnh/trang. Chọn **In bảng ảnh…** ở cuối panel, hoặc **⌘P** khi đang ở trang Bảng ảnh. Hộp thoại macOS có preview nhiều trang, chọn phạm vi trang, số bản và máy in. Bảng được dựng từ cùng nội dung PDF xuất; lệnh này không lấy canvas của tab ảnh để thay cho bảng. Bảng trống không cho in. Có thể hủy trong lúc chuẩn bị hoặc tại hộp thoại native.

## Chất lượng và trạng thái

Ứng dụng giữ tỷ lệ và cảnh báo khi PPI hiệu dụng dưới150. Bản in chỉ gồm nội dung nhìn thấy; lớp gốc đang ẩn sau tách nền/che vẫn nằm trong `.viephoto` nhưng không nằm trong PDF in. Khi vùng che hoặc tách nền còn ở preview, ViePhoto yêu cầu **Áp dụng hoặc Hủy** trước Save/Export/Print; kiểm preview đầu ra sau khi chốt.

Chọn **Lưu thành PDF…** trong hộp thoại macOS của ảnh hoặc bảng ảnh sẽ báo **“Đã lưu PDF qua macOS.”** Hủy hộp thoại không được báo như đã gửi lệnh in.

Thông báo “Đã chuyển lệnh in cho macOS” không có nghĩa printer đã ra giấy: xem hàng đợi, giấy/mực và driver của máy in. Hỗ trợ khổ tùy chọn/hai mặt/chất lượng phụ thuộc driver. Luồng local/PDF được kiểm bằng phần mềm; kết quả máy in vật lý và quản lý màu chuyên nghiệp cần kiểm riêng.
