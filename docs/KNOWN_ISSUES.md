# Vấn đề đã biết — ViePhoto 1.0.0 (build 32)

Cập nhật 02/12/2026. Các mục tồn đọng theo từng build trước đây (build 3–31) đã gộp lại ở đây; bản đầy đủ nằm trong lịch sử Git (commit `91c24b4` trở về trước).

## Phát hành và cài đặt

- **Ký số:** bản trên GitHub Releases chỉ ký ad-hoc, chưa notarize, vì máy phát triển chưa có chứng thư Developer ID Application. macOS chặn lần mở đầu cho tới khi người dùng chọn **Vẫn mở** (xem README).
- **Kiến trúc:** chỉ build arm64; chưa có bản cho Mac Intel.
- **Xcode:** cần Xcode 26 (SDK macOS 26). Xcode 16.4 không còn biên dịch được mã hiện tại (lỗi kiểu ở `WorkspaceWindowController.swift` và `IDPhotoEngine.swift`), nên CI GitHub Actions đã gỡ.
- **macOS 14–25:** nhánh hiệu ứng mờ (`NSVisualEffectView`) thay cho Liquid Glass chưa được chạy trên máy macOS 14 thật.
- **Tên kho:** kho GitHub vẫn là `nguyenduchai/PhotoAxis` dù ứng dụng đã đổi tên thành ViePhoto.

## Dữ liệu cũ

- **Làm nét:** dự án cũ từng lưu bán kính hoặc ngưỡng làm nét khác mặc định vẫn mở được, nhưng nay làm nét với bán kính 1 px và ngưỡng 0, nên kết quả có thể khác một chút.
- **Cài đặt không còn dùng:** các khóa `adjustment.presets.v1`, `adjustment.copy.v1`, `canvas.previewPreference.v1` có thể còn trong cài đặt máy nhưng app không đọc nữa. Vùng cài đặt `local.photoaxis.development` cũng được giữ sau khi chuyển sang ViePhoto.
- **Tệp `.paxcase` cũ:** nay chỉ là thư mục thường; dự án bên trong mở và lưu như tệp bình thường.

## Chức năng

- **Bộ gõ tiếng Việt:** chưa nghiệm thu Telex/VNI thật khi nhập chữ trên canvas; các ca kiểm thử IME bị bỏ qua khi máy không có nguồn Telex.
- **Bút vẽ:** chưa hỗ trợ lực nhấn bút; độ trễ với chuột/bút thật chưa đo bằng người vẽ tay.
- **In:** luồng PDF đã kiểm bằng phần mềm; chưa in thử trên máy in vật lý và chưa quản lý màu chuyên nghiệp.
- **Lưu ảnh:** PNG/JPEG/HEIC là ảnh đã gộp, không giữ lớp khi mở lại; đầu ra sRGB 8-bit, không giữ GPS/EXIF/HDR. Không hỗ trợ PSD, TIFF, RAW.
- **Thanh trên** chưa phải `NSToolbar` nên không tùy biến được.

## Kiểm thử

- Lần chạy gần nhất (build 31–32): Core 27/27; App 261 ca = 251 PASS / 10 SKIP / 0 FAIL; benchmark 6/6. Các ca SKIP gồm benchmark opt-in, IME và bố cục 1440×900 khi màn hình đang thu phóng.
- Test quét bố cục chỉ đo chữ một dòng và khoảng cách ngang giữa các control cùng cấp. Chế độ tối kiểm bằng mắt.
- Log Debug vẫn có cảnh báo Metal `MDB_MAP_FULL` và cảnh báo QoS khi chạy test; chưa ảnh hưởng kết quả.
