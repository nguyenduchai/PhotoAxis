# Công cụ thiết yếu — ViePhoto build 20

Các công cụ nằm trong workspace native hiện có. Không có trang Điều tra mới, workspace thứ hai, tài khoản hoặc dịch vụ mạng.

## 1. Vùng chọn đa giác

- Mở ảnh. Chọn **Vùng chọn → Vùng chọn đa giác** ở thanh công cụ bên trái, hoặc phím **L**.
- Bấm các đỉnh. Bấm lại điểm đầu (trong khoảng 7 pt) hoặc **Enter** để đóng. **Esc** hủy đa giác đang nhập và giữ vùng chọn đã chốt trước đó. Khi không còn thao tác chọn đang diễn ra, **Esc** bỏ vùng chọn. **⌘D** bỏ vùng chọn và dừng thao tác chọn đang diễn ra; thả chuột sau đó không dựng lại vùng cũ. Hành vi được sửa/kiểm ở build21; [báo cáo tester](bao-cao/KIEM_THU_TOAN_UNG_DUNG_2026-10-11.md).
- Thanh tùy chọn có **Thay vùng / Cộng vùng / Trừ vùng**, **Mềm mép 0–50 px**, **Đảo vùng**, **Bỏ chọn**. Cộng/trừ dùng cùng nhóm chữ nhật/elip/đa giác. Mềm mép cập nhật khi nhập số hợp lệ.
- Chuyển sang Cọ/Tẩy: nét mới chỉ tác động trong vùng chọn. Vùng chọn được giữ trong từng nét; bỏ vùng chọn sau đó không làm nét cũ lan ra ngoài.
- Các đường đứt thể hiện thành phần hình học; vùng cộng/trừ được tính theo thứ tự thao tác. Làm mềm mép dùng blur trên mask, không tự mở rộng canvas.
- Giới hạn: 256 đỉnh/đa giác, 32 thành phần và 1.024 đỉnh/vùng. Vùng chọn chưa vẽ là trạng thái thao tác; không lưu như một mục độc lập trong `.viephoto`.

## 2. Mặt nạ lớp ảnh

- Chọn một lớp ảnh thường. Trong **Thuộc tính → Mặt nạ lớp ảnh**, chọn **Thêm mặt nạ trắng**. Ảnh vẫn hiện nguyên trạng; app chọn Cọ và màu đen.
- Khi **Vẽ trên mặt nạ** bật: cọ đen ẩn, cọ trắng hiện; **Tẩy** hiện lại. **D** đặt màu đen/trắng, **X** đổi hai màu. Độ mềm/cỡ/opacity vẫn dùng bộ cọ hiện có. Nét cọ trên mặt nạ không tạo lớp Paint mới.
- Nhóm Mặt nạ có **Đảo / Bật–tắt / Xóa**. Tắt giữ các nét; xóa giữ ảnh nguồn. Undo/Redo áp dụng cả các lệnh này.
- Trong **Lớp**, thumbnail mặt nạ cạnh thumbnail ảnh có thể bấm để chọn đích vẽ. Bỏ chọn “Vẽ trên mặt nạ” để quay về luồng Cọ thông thường. Clone Stamp quay về luồng Paint, không ghi vào mặt nạ.
- Chỉ có một mặt nạ/lớp ảnh. Lớp bị khóa, ẩn hoặc mặt nạ bị tắt không nhận nét mới. Mặt nạ theo tọa độ lớp, đi theo Crop/biến đổi/phối cảnh; ảnh gốc vẫn nguyên.

### Sửa mép ảnh thẻ

Mặt nạ có thể ẩn thêm viền thừa trên lớp ảnh tách nền. **Cọ trắng chỉ hiện dữ liệu có trong nguồn của lớp đó**: một lớp tách nền đã raster với alpha bằng 0 không tự chứa lại phần tóc bị loại. ViePhoto giữ lớp/asset gốc để sửa thủ công mà không suy diễn chi tiết ảnh.

Để hiện lại tóc/vai từ bản gốc: chọn lớp ảnh gốc được giữ lại → thêm mặt nạ trắng → **Đảo** để có mặt nạ đen → bật lớp gốc và đưa nó lên trên lớp kết quả → chọn thumbnail mặt nạ và dùng **cọ trắng** ở phần cần phục hồi. Tẩy cũng hiện lại; cọ đen thu gọn lại. Nét này dùng pixel gốc. Cần tự đánh giá nền/mép và màu của vùng phục hồi, nhất là khi bản kết quả đã xử lý spill hoặc màu.

Mặt nạ phục vụ chỉnh ảnh/ghép ảnh. Công cụ **Làm mờ/che** hiện có vẫn dùng để che thông tin. `.viephoto` chứa nguồn; chia sẻ tài liệu cần bảo mật bằng ảnh/PDF đã tổng hợp phù hợp.

## 3. Curves, cân bằng trắng và làm nét

Chọn lớp ảnh → **Thuộc tính**; cuộn trong bảng khi cần.

- **Đường cong RGB tổng hợp**: kéo năm điểm ở các mức đầu vào 0 / 25 / 50 / 75 / 100%; điểm thay mức đầu ra. Có Đặt lại, Tương phản nhẹ, Sáng trung gian. Một lần kéo ghi một bước Undo; trong phiên có thể dùng Hủy/Áp dụng hiện có. Không có chỉnh riêng R/G/B hoặc adjustment layer mới.
- **Nhiệt độ màu**: âm làm lạnh, dương làm ấm. **Tint** chỉnh cân bằng xanh lá–đỏ tím. Giá trị tương đối −100…100, không phải Kelvin.
- **Lấy mẫu giấy/vùng xám**: bấm nút, rồi bấm vùng trung tính trên lớp đang chọn. App lấy mẫu 5×5 từ lớp chưa áp dụng điều chỉnh màu, giữ hình học/Scan/mặt nạ. Tránh đen, trắng cháy hoặc vùng trong suốt; Esc hủy lấy mẫu. Nguồn có ám quá mạnh có thể vượt giới hạn ±100 nên cần xem và chỉnh thêm.
- **Mức làm nét 0–200%**, **Bán kính 0,1–10 px**, **Ngưỡng 0–100**: dùng Unsharp chung với Scan. 0% không làm nét. Ngưỡng chọn thay đổi tương phản đủ lớn, không phải ngưỡng OCR. Không khôi phục chữ/chi tiết đã mất. Tránh làm nét chồng cả Scan và lớp ảnh nếu không cần.
- **Xem trước điều chỉnh (Trước)** bật/tắt để so sánh ở cùng zoom/pan/hình học. Chỉ bỏ qua các điều chỉnh màu của lớp đang chọn; không bỏ Scan, Crop hay mặt nạ. Đây là trạng thái xem, không ghi vào dự án; Save/Export/In vẫn dùng bản chỉnh sửa đã áp dụng. Đổi thông số sẽ trở về Sau.

Slider và đồ thị preview trực tiếp; khi kết thúc thao tác thì ghi một lệnh. Số chưa hợp lệ không được áp dụng; Escape/Cancel giữ bản đã commit. Giữ checkbox Điều chỉnh để bypass toàn nhóm hoặc Đặt lại để về giá trị gốc.

## 4. Mẫu Bảng ảnh trên máy

- Vào **Bảng ảnh**, thêm ảnh đang mở hoặc file. Chọn mẫu mặc định 2/4/6 ảnh A4 dọc hoặc 2 ảnh A4 ngang, hoặc tự đổi bố cục đang có.
- **Lưu bố cục thành mẫu…** với tên ≤64 ký tự, tối đa 20 mẫu người dùng. Có Chọn, Đổi tên, Xóa; mẫu mặc định không bị sửa/xóa.
- Mẫu chỉ lưu số ảnh/trang, chiều giấy và công tắc hiện tên file. Không lưu ảnh, đường dẫn, tiêu đề, ghi chú hay chú thích. Tên mẫu do người dùng đặt, nên dùng tên bố cục chung.
- Chọn mẫu giữ nguyên ảnh, thứ tự, tiêu đề, ghi chú và chú thích; preview đổi theo bố cục. Dữ liệu mẫu hỏng bị bỏ qua; không làm mất bảng ảnh đang soạn.
- Xuất PNG/PDF hoặc **In bảng ảnh** trong cùng trang. PDF xuất trực tiếp giữ A4 chính xác; PDF qua driver In native có thể làm tròn MediaBox đến điểm nguyên (≤0,5 pt). Kích thước và vị trí ảnh có kiểm tra độc lập; chọn đúng chiều giấy trong panel máy in.

## 5. Lưu và hiệu suất

Tài liệu có payload mới của mặt nạ, nét cọ giữ vùng đa giác hoặc điều chỉnh Curves/cân bằng trắng/làm nét lưu **schema 6**; reader mới đọc 1–6. Bản thân vùng chọn đang thao tác không được lưu như một đối tượng riêng. File baseline không dùng những dữ liệu này giữ version cũ phù hợp. App cũ không đọc schema 6; nguồn ban đầu vẫn nhúng trong dự án. Không dựa vào tên file để đánh giá compatibility.

Mask lưu nét và metadata; không tạo ảnh History cho từng điểm. Cache nét cọ và cache mặt nạ chia 32 MiB thành 16+16 MiB, giữ tổng quota cache dẫn xuất hiện hành 192 MiB. Preview nhẹ trong tương tác và đầy đủ khi dừng; Export/In không dùng bản preview giảm sampling. Quota không đồng nghĩa chứng nhận tốc độ/RAM ở mọi ảnh lớn.

Khi thanh tùy chọn vùng chọn thiếu chỗ, mở **… → Tùy chọn thêm** để chọn Thay/Cộng/Trừ, mềm mép, Đảo hoặc Bỏ vùng chọn. Đây là các tùy chọn của cùng công cụ, không mở workspace khác.
