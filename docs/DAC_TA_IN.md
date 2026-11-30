# In 1 — mở rộng theo yêu cầu 07/10/2026

Yêu cầu người dùng: “thêm chức năng In sao cho phù hợp nhé”. Mở rộng được ủy quyền ngoài baseline 1.0-draft.3; không thay schema `.paxis` hay các gate public.

- Tệp → In… / ⌘P: in snapshot tài liệu đang mở, bao gồm các lớp nhìn thấy và các chỉnh sửa đã chốt. Session đang chỉnh phải được giải quyết theo luồng hiện có; không in overlay công cụ, thước, guides hay lớp ẩn. Không sửa model, nguồn nhúng, History hoặc dirty state.
- Sheet AppKit riêng có preview trực tiếp: A4, Letter, giấy ảnh 10×15 cm; dọc/ngang; vừa vùng in, kích thước thực từ pixel/PPI, hoặc chiều rộng cm giữ tỷ lệ. Lề tối thiểu mm, 1–100 ảnh trên một trang, khoảng cách mm, dấu cắt ngoài góc. Căn giữa, nền giấy trắng; nét đứt vùng in chỉ xuất hiện trong preview.
- Tài liệu nhỏ có PPI ≥150, không vượt 10×15 cm bắt đầu ở kích thước thực; gồm preset ảnh thẻ 3×4/4×6. Kích thước vật lý lấy từ raster và PPI; không tự thu nhỏ/cắt để vượt giới hạn. Bố trí vượt vùng in bị chặn, cần giảm số ảnh/lề hoặc đổi khổ/chiều giấy. Fit giữ tỷ lệ và chọn lưới vừa trang.
- Preview render tối đa cạnh1024px, lưu lại trong sheet; sửa bố trí chỉ vẽ lại preview. Worker xuất dựng full resolution một lần, dùng lại khi lưu PDF/chọn máy in; PDF được mã hóa và ghi atomic trên actor riêng. Có thể hủy khi chuẩn bị; không để callback cũ mở luồng in sau khi đóng.
- Lưu PDF… mở NSSavePanel; PDF một trang đúng media box, ảnh full resolution và dấu cắt tùy chọn. PDF không có nguồn ẩn, OCR text, EXIF/GPS hay preview chrome.
- Chọn máy in… dùng NSPrintPanel của macOS để chọn printer, paper/orientation và số bản giấy. Kiểm lại bố trí với khổ cuối và `imageablePageBounds` trước tạo NSPrintOperation; không gửi job khi ảnh không vừa. Chặn N-up hoặc scale thứ hai trước gửi job để giữ bố trí/kích thước ảnh thẻ. Trạng thái thành công chỉ là giao job cho macOS, không phải xác nhận tờ giấy đã in.
- Bảng ảnh có In bảng ảnh… và ⌘P theo ngữ cảnh. Dựng cùng PDF raster an toàn đã dùng để xuất bảng; PDFKit/native preview, chọn trang và số bản, tự thu nhỏ khi cần để bảng không bị cắt. Không lẫn số ảnh trên trang với số bản giấy.
- VI/EN ngay từ đầu. Một workspace, không menu điều tra mới. Ký ad-hoc và cài local theo ủy quyền thường xuyên; không tự push/public.

Không gồm: CMYK/soft proof, quản lý ICC máy in chuyên nghiệp, in poster ghép nhiều tờ, template giấy tem, chuẩn hóa ảnh hộ chiếu hoặc chứng nhận kích thước vật lý trên máy in chưa kiểm. Tùy chọn nâng cao, chất lượng giấy và hai mặt tùy driver. Màu/kích thước tờ thực còn phụ thuộc printer/driver; phải kiểm giấy thật trước dùng yêu cầu chính xác cao.
