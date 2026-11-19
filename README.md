# PhotoAxis

Ứng dụng chỉnh sửa ảnh **native trên macOS**, dành cho xử lý tài liệu scan, chỉnh ảnh, OCR tiếng Việt, che thông tin, lập bảng ảnh, ảnh thẻ và In. Một workspace AppKit/Metal/Core Image, chạy offline; không tài khoản, cloud, telemetry hoặc AI sinh ảnh.

**Bản local hiện tại: PhotoAxis 1.0.0 (25), kiểm/cài 19/11/2026, đã cài và mở trong Applications.** Build 25 thêm: ảnh Bảng ảnh nằm sát chú thích, danh sách ảnh hiện chú thích. Đánh giá lại giao diện/thuật toán: nét cọ đang vẽ ≈ 10 ms (trước 4,8 s), 300 nét ấm ≈ 24 ms, pan ≈ 11 ms; panel phải Thuộc tính trên, Lớp/Lịch sử dưới; theme tự theo hệ thống; mô-đun Điều tra đã gỡ (tệp cũ vẫn mở được). [Báo cáo đánh giá](docs/bao-cao/DANH_GIA_GIAO_DIEN_THUAT_TOAN_2026-11-12.md). Trước đó: PhotoAxis 1.0.0 (23), kiểm/cài 12/10, đối chiếu 14/10/2026. Tối ưu Mở ảnh/.paxis bằng giảm hash/JSON/decode lặp và lần cập nhật workspace. Cùng fixture Release: worker JPEG/PNG 24 MP giảm3,7%/6,7%; reader dự án nhiều điểm cọ giảm51,2%; cache ấm nhập lại cùng bytes giảm93–94%. Tab-ready JPEG gần như không đổi; không coi đây là chứng nhận thời gian mở từ chọn tệp đến desktop frame.341 ca unique334 PASS/0 FAIL/7 SKIP sau hai ca Release đo thực. [Báo cáo tối ưu Mở](docs/bao-cao/TOI_UU_MO_TEP_2026-10-12.md). Lưu/⌘S giữ PNG/JPEG/HEIC/HEIF/.paxis đang mở; [hướng dẫn Lưu](docs/HUONG_DAN_LUU_DUNG_DINH_DANG.md). Gói thiết yếu T01–T03 giữ nguyên; [hướng dẫn công cụ](docs/HUONG_DAN_CONG_CU_THIET_YEU.md).

**Dọn local 10/11/2026:** chỉ còn `/Applications/PhotoAxis.app` 1.0.0 (23), payload/chữ ký không đổi. Ngày 19/11/2026 thay bằng build 24 rồi build 25 theo cùng quy tắc, chỉ còn một app. Đã xóa app QA/backup/trùng và gói cũ; những lần bàn giao build sau chỉ giữ bản mới nhất đã xác minh. Receipt lịch sử giữ nguyên thông tin tại thời điểm kiểm, không bảo đảm binary cũ vẫn còn sau đợt dọn này. [Báo cáo](docs/bao-cao/DON_PHIEN_BAN_CU_2026-11-10.md).

Các tiện ích đang dùng là **OCR tiếng Việt, Bảng ảnh, Làm mờ/che và Ảnh thẻ** trên ảnh đang mở. Những chức năng điều tra rộng trước đây đã được bỏ khỏi giao diện theo yêu cầu người dùng. [Hướng dẫn OCR/Bảng ảnh/bảo mật](docs/HUONG_DAN_OCR_BANG_ANH_BAO_MAT.md), [Scan](docs/HUONG_DAN_SCAN.md), [Brush/Clone](docs/HUONG_DAN_BRUSH_CLONE.md), [Ảnh thẻ](docs/HUONG_DAN_ANH_THE.md), [In](docs/HUONG_DAN_IN.md), [Cài đặt](docs/HUONG_DAN_CAI_DAT.md).

`.paxis` giữ layer editable và nguồn ảnh nhúng. Reader hỗ trợ schema 1–6; schema 6 dành cho payload mới của gói thiết yếu. PNG/JPEG/HEIC/PDF là đầu ra đã tổng hợp. Lưu ảnh ghi đè tệp đang mở theo yêu cầu đã duyệt; dùng Lưu thành .paxis để giữ lớp editable. Mặt nạ giữ nguồn trong dự án; dùng đầu ra đã rà soát để chia sẻ thông tin cần bảo mật.

**Chưa đủ điều kiện phát hành stable public (`releaseReady=false`).** Kiểm thử tự động, benchmark và native có bằng chứng theo phạm vi; synthetic Telex build21 còn FAIL chưa giải quyết, hai ca Telex build23 SKIP do host không kích hoạt được bộ gõ; một fixture chân dung có provenance đã chạy Vision PASS, các gate máy đích/IME thật/VoiceOver/máy in/tải dài hạn/nghiệm thu A01–A43/ký-notarize/cài sạch chưa đóng. Bản cài local ad-hoc không thay bộ cài public. [Tiến độ](docs/TIEN_DO_TRIEN_KHAI.md) · [Ma trận nghiệm thu](docs/MA_TRAN_NGHIEM_THU.md) · [Readiness](docs/READINESS_PUBLIC.json).

[Website Việt/Anh](https://nguyenduchai.github.io/PhotoAxis/) · [Mã nguồn](https://github.com/nguyenduchai/PhotoAxis) · [Báo lỗi](https://github.com/nguyenduchai/PhotoAxis/issues). Bản Release local23 và tài liệu chặng này chưa được push/deploy; website và các DMG lịch sử có phiên bản riêng.

**Giấy phép: GNU GPL phiên bản 3 (GPL-3.0-only).** Copyright (C) 2026 PhotoAxis contributors. Bạn có thể phân phối lại và sửa đổi theo GNU General Public License phiên bản 3 do Free Software Foundation công bố. Phần mềm được cung cấp không có bảo đảm, kể cả bảo đảm về khả năng thương mại hoặc phù hợp một mục đích cụ thể. Xem [toàn văn LICENSE](LICENSE). Framework hệ thống và tài nguyên bên ngoài theo điều khoản của chủ sở hữu tương ứng.

Build bằng Xcode trên macOS Apple Silicon:

```sh
./scripts/check.sh
./scripts/build.sh Release
open PhotoAxis.xcodeproj
```

- [Build/test, mở app và cấu hình máy](docs/HUONG_DAN_BUILD.md)
- [Kiến trúc và hợp đồng tọa độ/layer/clip/màu/jobs](docs/KIEN_TRUC.md)
- [Hợp đồng dữ liệu `.paxis`](docs/HOP_DONG_DU_LIEU_PAXIS.md)
- [Quyết định kỹ thuật](docs/QUYET_DINH_KY_THUAT.md)
- [Fixture tự tạo và kế hoạch dữ liệu thử](Fixtures/README.md)
- [Thành phần và giấy phép](docs/THANH_PHAN_VA_GIAY_PHEP.md)
- [Bộ prompt xây dựng đến public](docs/prompts/README.md)
- [Đặc tả V1.0 — 1.0-draft.3 đã duyệt](docs/DAC_TA_V1.0.md)
- [Gói thiết yếu đã chốt](docs/DAC_TA_TINH_NANG_THIET_YEU.md)
- [43 ca nghiệm thu V1.0 — chưa hoàn tất](docs/CHECKLIST_NGHIEM_THU_V1.0.md)
- [Kế hoạch public](docs/KE_HOACH_PUBLIC.md), [runbook phát hành](docs/RUNBOOK_PHAT_HANH.md), [website](website/README.md)

Các báo cáo P00–P16/build 1–20 trong `docs/bao-cao` là lịch sử theo từng binary và phạm vi thử, không phải bằng chứng của build 21. Mốc 19/43 PASS thuộc nghiệm thu build 3. Source công khai ban đầu từ snapshot build 3; lịch sử trước đó giữ local trên nhánh `local/implementation-history`. Không suy kết quả hiện hành từ số ca hoặc commit cũ.
