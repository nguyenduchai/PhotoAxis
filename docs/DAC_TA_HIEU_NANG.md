# Đợt tối ưu hiệu năng — được duyệt 05/10/2026

Người dùng chốt khuyến nghị ba nhóm và yêu cầu thực hiện ngay. Phạm vi là PhotoAxis native hiện hành: chỉnh sửa, Scan, Brush/Clone Stamp, OCR tiếng Việt, Bảng ảnh và Làm mờ/che. Các trang điều tra đã bỏ không được đưa trở lại. Không đổi giới hạn tài liệu, chất lượng ảnh xuất, nguồn nhúng hoặc cơ chế Undo/Redo/lưu an toàn.

## Nội dung và kiểm chứng

| Mã | Nội dung | Bằng chứng yêu cầu |
| --- | --- | --- |
| H01 | Đo bản trước và sau trên cùng máy/tệp, ít nhất 5 lượt | Release worker, native presentation, bộ nhớ; ghi tải/máy và giới hạn |
| H02 | Một công việc dựng đang chạy và một trạng thái mới nhất chờ | Không tích hàng đợi; không hồi sinh kết quả sau hủy/đổi tab |
| H03 | Cache có giới hạn cho chữ, hình, clip, mặt nạ nét vẽ | Đối chiếu pixel với đường không cache; invalidation/crop/phối cảnh |
| H04 | Ảnh nguồn thu nhỏ dành riêng cho xem trước khi kéo | Full sampling sau ngừng; nguồn và ảnh xuất giữ nguyên |
| H05 | Thử dựng trực tiếp GPU, chỉ chọn khi nhanh hơn và đúng ảnh | Texture GPU đã hoàn thành so với bitmap; readback kiểm màu/tọa độ |
| H06 | Giảm cập nhật danh sách layer/thumbnail trong thao tác liên tục | Selection/visibility/lock/ngôn ngữ/Scan vẫn đúng |
| H07 | Brush/Clone tái sử dụng mặt nạ các nét không đổi | Nét đang kéo chỉ invalidates chính nó; opacity/clone/Undo/source |
| H08 | Làm mờ/che cache patch và cập nhật liên tục | Apply chỉ dùng đúng thông số mới nhất; vùng kín và ngoài vùng đúng |
| H09 | Bảng ảnh cache thumbnail, giữ lại view khi sửa chú thích | Không giải mã lại ảnh không đổi; xuất 300 PPI, không giữ nội dung ẩn |
| H10 | OCR dựng trực tiếp ROI từ committed canvas | Pixel ROI bằng crop từ full composite; không đổi chế độ accurate |
| H11 | Tách công việc tiện ích/lưu khỏi worker tương tác, giới hạn cache | Background không xếp trước frame trên cùng actor; quota/lifecycle |
| H12 | Giảm băm/dựng preview không cần thiết khi lưu | Chỉ tin byte immutable đã kiểm SHA; input không tin cậy vẫn kiểm; atomic/recovery |
| H13 | Giữ trace cục bộ tùy chọn và báo cáo trung thực | Không telemetry; không coi worker/probe mô phỏng là nghiệm thu chuột thật |

## Mục tiêu

Giữ đặc tả 1.0-draft.3: bộ cơ bản JPEG 6000×4000/10 layer, ≥30 fps trong phần lớn thao tác, cập nhật p95 ≤100 ms; ảnh rõ sau ngừng ≤500 ms; mở 24 MP ≤3 s, PNG24 MP ≤10 s. Máy chuẩn M1/16 GB/SSD; ghi rõ khi đo trên máy khác. Bộ 40 MP/50 layer/5 tab dùng đánh giá ổn định, không áp tốc độ của bộ cơ bản.

Mục tiêu bổ sung: preview 1–5 vùng bảo mật trên ảnh cạnh 2.000 px p95 ≤150 ms; trang bảng ảnh 1–6 ảnh khi cache ấm p95 ≤250 ms. Worker chỉ là một phần thời gian này; cần ghi riêng thời gian UI/presentation. OCR đo chuẩn bị ảnh và Vision lần đầu/lần sau riêng; không cam kết tăng tốc nhận dạng nếu chưa đo mô hình hệ điều hành.

Không tự nâng releaseReady, thay qualification M1/macOS14/IME/Developer ID/notary hay phát hành stable bằng kết quả trên máy phát triển. Báo cáo triển khai: `docs/bao-cao/HIEU_NANG_2026-10-05.md`.
