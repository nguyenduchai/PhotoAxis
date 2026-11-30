# Thiết kế Cài đặt — 08/10/2026

**DONE bản đề xuất và kiểm tra bản xem trước. Chưa triển khai native.**

Đã đọc hiện trạng build 18, đối chiếu cửa sổ/giá trị mặc định/phím tắt với mã nguồn và ảnh native build 17. Đã tạo [phương án chi tiết](../DE_XUAT_CAI_DAT_2026-10-08.md), bố cục bảy nhóm và bản tương tác trong cuộc trò chuyện. Các mục mới có nhãn riêng, footer ghi rõ chưa áp dụng vào PhotoAxis.

## Kiểm tra bản xem trước

| Nội dung | Kết quả | Bằng chứng / phạm vi |
|---|---|---|
| HTML fragment và dung lượng | PASS | 22.975 byte, không có document wrapper, không có literal quote escape lỗi |
| JavaScript | PASS | `node --check` mã script trích từ fragment, exit 0 |
| Bảy trang ở chiều rộng DOM 736 px | PASS | Mỗi trang không overflow ngang, không có control/nhãn ra ngoài root; `layout-standard.json` |
| Bảy trang ở chiều rộng DOM 301–320 px | PASS | Chiều rộng phụ thuộc scrollbar của wrapper; không overflow/control ra ngoài root; `layout-narrow.json` |
| Sáng/Tối/Theo hệ thống | PASS | Local CSS color-scheme thay tương ứng light/dark/light dark; nút có trạng thái pressed |
| Điều khiển phụ thuộc | PASS | PNG vô hiệu chất lượng JPEG; JPEG bật lại; tắt lưới vô hiệu kích thước ô lưới |
| Khôi phục theo nhóm | PASS | Khôi phục Không gian bật lại lưới, giữ lựa chọn JPEG của Xuất & In; xác minh checkbox bằng thuộc tính DOM `checked` |
| Tìm kiếm | PASS | `phuc hoi` tìm được chu kỳ phục hồi; chuỗi không khớp có trạng thái rỗng rõ |
| Console trình duyệt | PASS theo lượt kiểm | Không có error/warn được ghi nhận ở lượt đọc |
| Native VI/EN, VoiceOver, UserDefaults, In/Xuất thực | CHƯA KIỂM CHỨNG cho thiết kế mới | Cần triển khai AppKit rồi kiểm; bản xem trước không chứng nhận hành vi ứng dụng |

Lưu ý đo: browser viewport override và khung DOM có tỷ lệ hiển thị khác nhau trên IAB; báo cáo dùng kích thước DOM thực đọc được. Ảnh có bố cục chuyển sang dạng xếp dọc ở khung hẹp. Không coi ảnh trình duyệt là ảnh native hoặc chứng cứ không lỗi trên mọi thiết bị.

Một phép kiểm ban đầu đọc HTML attribute `checked` trả false vì checkbox được tạo bằng thuộc tính DOM; đã kiểm lại `element.checked === true` và xác nhận hành vi khôi phục đúng. Không ghi phép kiểm sai này thành lỗi sản phẩm.

## Bằng chứng

[Thư mục bằng chứng](bang-chung/SETTINGS-DESIGN-20261008/README.md), [bố cục chuẩn](bang-chung/SETTINGS-DESIGN-20261008/layout-standard.json), [bố cục hẹp](bang-chung/SETTINGS-DESIGN-20261008/layout-narrow.json).

![Bản đề xuất Cài đặt — sáng](bang-chung/SETTINGS-DESIGN-20261008/proposal-light.png)

![Bản đề xuất Cài đặt — tối](bang-chung/SETTINGS-DESIGN-20261008/proposal-dark.png)

![Bản đề xuất Xuất và In](bang-chung/SETTINGS-DESIGN-20261008/proposal-output.png)

Không sửa mã ứng dụng, schema hoặc UserDefaults PhotoAxis. Không build/cài DMG mới trong chặng đề xuất; Applications vẫn là bản đã kiểm trước đó. Gate public không đổi.

## Tiếp theo

Chốt phương án rồi triển khai ưu tiên P1: shell/hàng cài đặt, tìm kiếm, tooltip, zoom, mặc định In và tra cứu phím tắt. P2 chất lượng preview cần đo trước khi đưa vào app. Sau thay đổi native và kiểm tra phù hợp: build Release, tự cập nhật Applications, giữ bản cũ và bảo toàn tài liệu theo ủy quyền hiện có.
