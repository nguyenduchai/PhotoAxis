# Thiết kế lại Cài đặt PhotoAxis — 08/10/2026

**Trạng thái: đã được người dùng chốt và đã triển khai native trong build 19.**

Phần dưới giữ nội dung phương án tại thời điểm đề xuất (baseline build 18). Kết quả thực hiện, đo preview, kiểm thử và cài Applications được ghi ở [báo cáo triển khai](bao-cao/CAI_DAT_NEN_MO_DAU_2026-10-08.md). Các mục P1 và preview có đo tác động đã hoàn tất; mẫu Bảng ảnh đặt tên và xuất/nhập cài đặt vẫn là ý tưởng sau này.

Yêu cầu: thiết kế chuyên nghiệp, hiện đại, khoa học và đề xuất các tùy chọn cần bổ sung. Phương án dựa trên mã nguồn build 18 và bằng chứng giao diện build 17, không dùng bản xem trước làm bằng chứng nghiệm thu native. Không thay build, ứng dụng trong Applications hoặc gate public trong chặng thiết kế này.

## 1. Đánh giá hiện trạng

- Sáu nhóm đang có: Chung, Giao diện, Không gian làm việc, Canvas, Cọ mặc định, Tệp. Chung và Giao diện chia tách ngôn ngữ/theme, khiến người dùng phải chuyển trang cho hai lựa chọn liên quan.
- Cửa sổ hiện có kích thước ban đầu 940 × 660 pt, tối thiểu 880 × 560 pt. Sidebar 214 pt; nhãn hàng cố định 156 pt; popup 220 pt. Hai card lớn trong trang Giao diện còn nhiều khoảng trống; một card chỉ chứa lời giải thích về màu ảnh.
- Đã có Tối/Sáng/Theo hệ thống, vi/en/system, chiều rộng bảng 260–420 pt, một/hai cột công cụ, bảng/thước, đơn vị px/mm/cm/in, nền/lưới trong suốt, mặc định cọ, vòng con trỏ, phục hồi 10/30/60 giây, PNG/JPEG/chất lượng/giữ tỷ lệ.
- Theme/bố cục/canvas/vòng cọ áp dụng ngay. Đổi ngôn ngữ cần mở lại ứng dụng; mặc định cọ dùng khi tạo hoặc mở tài liệu tiếp theo; xuất dùng cho hộp thoại mới. Footer chung hiện chưa nêu đủ khác biệt này.

Nguồn kiểm tra: `Sources/PhotoAxisApp/NativeWorkspace/SettingsWindowController.swift`, `WorkspacePreferences.swift`, `Sources/PhotoAxisApp/Commands/PaintEditing.swift`, `AppDelegate.swift`, `NativeWorkspace/PrintLayout.swift`, và `docs/bao-cao/bang-chung/TESTER-20261007/build17-en-settings-light.png`.

## 2. Bố cục đề nghị

Giữ một cửa sổ Cài đặt native, dùng sidebar trái và nội dung phải. Gom thành bảy nhóm theo hành vi của người dùng. Khoảng cách thống nhất, đường phân cách nhẹ, nhãn và mô tả bên trái, điều khiển bên phải. Chỉ phần nội dung dài cuộn dọc; sidebar và footer đứng yên trong ứng dụng native. Không dùng các khối lớn chỉ để chứa một đoạn giải thích.

| Nhóm | Nội dung | Tình trạng |
|---|---|---|
| Giao diện | Theme, ngôn ngữ, gợi ý công cụ | Theme/ngôn ngữ đã có; công tắc gợi ý là đề xuất mới |
| Không gian | Bảng điều khiển, cột công cụ, thước/đơn vị, nền vùng ảnh và lưới trong suốt | Các tùy chọn đã có; gộp Không gian và Canvas |
| Công cụ | Vòng kích thước cọ, kích thước/độ cứng/độ đậm mặc định, Clone Stamp liên tục | Đã có; đổi bố cục và giải thích phạm vi áp dụng |
| Tệp & Phục hồi | Chu kỳ phục hồi, zoom khi mở ảnh | Phục hồi đã có; zoom là đề xuất mới |
| Xuất & In | PNG/JPEG, chất lượng, giữ tỷ lệ; mặc định giấy/chiều/lề/khoảng cách | Xuất đã có; lưu mặc định In là đề xuất mới |
| Hiệu năng | Tự động / ưu tiên độ mượt khi preview | Tùy chọn mới, cần đo và xác nhận tác động |
| Phím tắt | Tra cứu thao tác cố định, tìm kiếm | Trang tra cứu mới; phím tắt hiện hành giữ nguyên |

Đưa phiên bản và thông tin native/offline xuống cuối sidebar, không chiếm một nhóm riêng. OCR tiếng Việt và Bảng ảnh tiếp tục ở luồng công cụ của ảnh đang mở; các tham số của từng tác vụ giữ trong công cụ tương ứng. Không có nhóm Điều tra hoặc chế độ Tập trung/Đầy đủ.

Thông số cho triển khai native: kích thước đề nghị 960 × 680 pt, tối thiểu 800 × 560 pt, sidebar khoảng 190 pt, padding nội dung 24 pt, nhãn 13 pt, mô tả tối thiểu 11 pt. Đây là thông số thiết kế ban đầu, phải kiểm lại trên app ở VI/EN, Retina và màn hình nhỏ. Dùng Auto Layout/NSStackView thay các frame và độ rộng nhãn cố định dễ bị cắt chữ. Giữ control và hành vi bàn phím của AppKit.

## 3. Bổ sung nên thực hiện trước

| Ưu tiên | Tùy chọn / tiện ích | Mặc định đề nghị | Phạm vi và điều kiện |
|---|---|---|---|
| P1 | Tìm cài đặt toàn bộ nhóm | Ô tìm kiếm trống | Tìm theo tên/mô tả/từ đồng nghĩa VI/EN; chấp nhận gõ không dấu. Hiện kết quả ngay; không tự đổi giá trị khi tìm |
| P1 | Bật/tắt gợi ý công cụ | Bật | Chỉ ảnh hưởng tooltip, giữ tên/phím tắt trong hướng dẫn và khả năng truy cập |
| P1 | Zoom khi mở ảnh/dự án | Vừa cửa sổ | Lựa chọn Vừa cửa sổ/100%; chỉ áp dụng tab vừa mở, không tác động tab hiện tại hoặc kích thước ảnh |
| P1 | Mặc định hộp thoại In | A4, dọc, lề 10 mm, khoảng cách 3 mm | Hộp thoại mới đọc mặc định; người dùng vẫn chỉnh được. Không ghi nhớ máy in, không gửi job khi đổi cài đặt; không ép thay PPI/kích thước thực |
| P1 | Tra cứu phím tắt | Phím hiện hành | Lấy từ nguồn lệnh/menu để tránh lệch tài liệu. Xuất là ⌥⇧⌘S, không bịa tổ hợp mới. Giai đoạn đầu chưa cho gán lại |
| P2 | Ưu tiên preview | Tự động | Chỉ chọn Tự động/Ưu tiên độ mượt nếu pipeline có hành vi khác biệt được đo. Khi ngừng thao tác phải hoàn thiện preview; xuất/in vẫn full resolution. Không hứa tăng FPS trước kiểm chứng |

Không thêm tùy chọn kỹ thuật chỉ vì có thể thêm: công tắc GPU, tỷ lệ RAM tùy ý, thay giới hạn lịch sử, dọn toàn bộ dữ liệu, cloud/telemetry/updater. Giới hạn 100 bước/128 MiB và quota của đặc tả vẫn giữ. Thiết kế phải giúp người dùng hoàn thành công việc và không tạo nhiều trạng thái khó kiểm thử.

Có thể cân nhắc sau khi P1 đã ổn định: mẫu Bảng ảnh do người dùng đặt tên và lưu trên máy, và xuất/nhập **chỉ cài đặt** để chuyển máy. Hai nội dung này chưa nằm trong gói đề nghị triển khai trước và chưa được thể hiện là tính năng hiện có.

## 4. Quy tắc trải nghiệm

- Giá trị hợp lệ được lưu tự động; không cần nút Áp dụng chung. Dưới từng nhóm ghi rõ “áp dụng ngay”, “tài liệu tiếp theo” hoặc “cần mở lại ứng dụng”. Ngôn ngữ không làm đổi chữ/nội dung trong ảnh.
- Sáng/Tối/Theo hệ thống luôn hiện thành ba lựa chọn dễ nhận biết. Theme không làm đổi pixel, lịch sử hay màu ảnh xuất. Nền vùng ảnh là tùy chọn độc lập trong Không gian.
- Mỗi hàng có nhãn rõ; mô tả chỉ viết khi cần giải thích. Đơn vị luôn nhìn thấy. Khi nhập số chưa hợp lệ: nêu giới hạn ngay bên cạnh, giữ giá trị hợp lệ đã lưu, không ghi giá trị lỗi.
- PNG làm control chất lượng JPEG không hoạt động, nhưng giữ giá trị JPEG đã chọn. Tắt lưới trong suốt làm kích thước ô lưới không hoạt động. Người dùng vẫn nhìn thấy lý do/phạm vi của control.
- Khôi phục chỉ tác động nhóm đang mở. Không xóa tài liệu, recovery hoặc lịch sử. Giai đoạn đầu không có nút reset toàn bộ.
- Chu kỳ phục hồi có 10/30/60 giây; không thêm lựa chọn tắt bảo vệ. Bản phục hồi riêng không được mô tả như tự ghi đè file dự án hoặc ảnh gốc.
- Hộp thoại In dùng PPI và ngữ cảnh tài liệu để chọn cách đặt ảnh hiện có; cài đặt mới không tự thu nhỏ ảnh kích thước thực để ép vừa giấy.
- Dịch đầy đủ VI/EN, giữ native keyboard focus/VoiceOver. Màu selected có nhãn/trạng thái, không dựa riêng vào màu. Không render ảnh hoặc chạy benchmark khi chỉ chuyển trang Cài đặt.

## 5. Bản xem trước và xác minh

Bản tương tác được đưa trực tiếp trong cuộc trò chuyện: sidebar, theme, tìm kiếm, control liên quan và khôi phục theo nhóm. Các control có nhãn “Mới” là đề xuất, chưa có trong app. Mọi thay đổi trong bản này chỉ đổi trạng thái bản xem trước; không ghi UserDefaults của PhotoAxis.

Đây là một phương án thống nhất. Khi triển khai cần chạy kiểm thử native cho theme/System, VI/EN, validation, reset đúng phạm vi, phục hồi/đóng mở app, Xuất/In và bảo toàn tài liệu. Bản xem trước không thay thế các kiểm thử đó.

Kết quả xác minh bản xem trước và đường dẫn bằng chứng được ghi ở báo cáo `docs/bao-cao/THIET_KE_CAI_DAT_2026-10-08.md`.

## 6. Trình tự triển khai sau khi chốt

1. Thiết kế lại shell/hàng cài đặt và di chuyển các mục hiện có; giữ đọc được UserDefaults cũ, không reset tùy chọn người dùng.
2. Thêm tìm kiếm, tooltip/zoom và mặc định In; thêm trang tra cứu phím tắt từ nguồn lệnh. Giữ OCR/Bảng ảnh trong công cụ đang mở.
3. Chỉ bổ sung lựa chọn preview sau phép đo có ý nghĩa; nếu chưa có lợi ích đủ rõ thì tiếp tục dùng tự động và chưa hiện nhóm trống.
4. Kiểm tra phù hợp, build Release và tự cập nhật `/Applications/PhotoAxis.app` theo ủy quyền hiện có, giữ bản cũ và bảo toàn tài liệu chưa lưu. Cập nhật hướng dẫn/tiến độ/bằng chứng; gate public không tự đóng theo thay đổi Cài đặt.
