# Các công cụ cơ bản — build12

**Workspace từ build 13:** chỉ có một bố cục. Dưới bốn mục Chỉnh sửa/OCR/Bảng ảnh/Làm mờ–che, dùng các tab **Thuộc tính · Lớp · Lịch sử** để mở nội dung cần thao tác. Thuộc tính có màu và thông số của lớp đang chọn; Lớp dùng chọn/sắp xếp/độ mờ; Lịch sử dùng hoàn tác. Nút **Thu gọn các bảng** nằm cạnh mô tả ở đầu bảng và luôn có trong mọi trang; mở lại bằng nút mũi tên ở cạnh phải hoặc menu Xem. Kéo đường chia để đổi độ rộng. Cài đặt → Chung vẫn có Tối, Sáng, Theo hệ thống. Lựa chọn Tập trung/Đầy đủ của build 12 đã bỏ.

**Tẩy (E):** trước tiên vẽ bằng Brush hoặc Clone, chọn lớp vẽ ở tab Lớp. Chọn E, chỉnh cỡ/độ cứng/độ đậm ở options bar và kéo trên ảnh. Thả chuột chốt một lệnh Undo; Escape hủy nét đang kéo. Tẩy xóa độ trong suốt trong lớp vẽ và để lộ lớp bên dưới, giữ nguyên ảnh nguồn. Chỉ tẩy lớp vẽ hiện, không khóa, chưa biến đổi, có kích thước canvas hiện hành. Khi điều kiện không đúng, tooltip ở options bar giải thích. Không tẩy lớp ảnh/text/shape hoặc lớp Paint đã Move/Crop/scale/Perspective.

**Vùng chọn:** M là chữ nhật; Shift+M là elip hoặc mở nhóm bằng giữ/click phải icon vùng chọn. Kéo trên canvas; giữ Shift trong lúc kéo để tạo vuông/tròn. Chuyển B/E/S để dùng cọ/tẩy/clone bên trong vùng đó. ⌘D hoặc nút Bỏ vùng chọn xóa đường viền. Các nét đã chốt vẫn được giới hạn đúng sau khi bỏ chọn. Vùng chọn hiện hành thuộc từng tab, không lưu vào project, không tạo History riêng; thay kích thước canvas xóa lựa chọn.

**Levels:** chọn lớp ảnh → Thuộc tính. Dùng Điểm đen/Trung gian/Điểm trắng, nhìn trực tiếp trên canvas. Black phải nhỏ hơn White. Bỏ Bật chỉnh ảnh để so sánh nguồn chưa chỉnh; Reset trả toàn bộ chỉnh ảnh về mặc định. Histogram là độ sáng nguồn, mẫu cạnh tối đa512px, không phải histogram hậu chỉnh và không phải biểu đồ riêng từng kênh RGB. Kéo slider chốt một Undo khi thả; nhập số xem ngay, Return chốt, Escape hủy.

**Dùng lại thiết lập:** Sao chép chỉnh ảnh trên lớp ảnh đã chốt, chuyển sang lớp ảnh khác và Dán. Menu Thiết lập đã lưu → Lưu thiết lập có tên; tên duy nhất, tối đa64ký tự, tối đa20preset. Chọn preset để áp dụng một Undo; Xóa thiết lập để xóa mục đã lưu. Preset chỉ chứa thông số chỉnh ảnh, không chứa ảnh hay nội dung tài liệu.

**Căn:** V là Move. Bật Đường căn để bắt cạnh/tâm của lớp vào cạnh/tâm canvas; giữ Option để di chuyển tự do. Menu Căn theo canvas có Trái/Phải/Trên/Dưới; nút Căn giữa đưa lớp về tâm. Khi options bar thiếu chỗ, dùng nút … để tìm các lựa chọn này. Không hỗ trợ chọn nhiều lớp/distribute.

**Màu:** I → chọn vùng lấy mẫu1×1,3×3,5×5 ở options bar, click ảnh đang mở. Các ô màu nhỏ trong bảng Màu là tám màu gần đây; click dùng lại.

**Xuất nhanh:** menu ở góc phải options bar → chọn WebJPEG, PNGgốc hoặc PNGin300PPI. Sheet hiển thị định dạng, kích thước pixel, PPI và preview; chọn nơi lưu. PNGin chỉ thay metadataPPI, không sinh thêm pixel. WebJPEG dùng nền trắng khi có vùng trong suốt, quality85 và không phóng to ảnh nhỏ. Xuất làm phẳng lớp hiện và bỏ metadata nguồn như luồng xuất hiện có; lưu .viephoto giữ lớp/nguồn và tham số để chỉnh tiếp.

Dự án dùng tẩy/vùng chọn trên nét hoặc Levels không trung tính dùng schema5 và cần build12 hoặc mới hơn. Dự án cũ1–4 vẫn mở được. Undo hiện tại không được lưu qua việc đóng/mở project; recovery chỉ chứa trạng thái đã chốt.
