# PhotoAxis

Ứng dụng chỉnh sửa ảnh **native trên macOS**, dành cho xử lý tài liệu scan, chỉnh ảnh, OCR tiếng Việt, che thông tin, lập bảng ảnh, ảnh thẻ và In. Một workspace AppKit/Metal/Core Image, chạy offline; không tài khoản, cloud, telemetry hoặc AI sinh ảnh.

**Bản local hiện tại: PhotoAxis 1.0.0 (22), chốt bàn giao 12/10/2026.** Lưu/⌘S ghi lại PNG/JPEG/HEIC/HEIF hoặc .paxis đang mở; Lưu thành chọn định dạng mới và giữ đích đó cho lần lưu sau. 334 ca Debug:326 PASS/0 FAIL/8 SKIP,9 ca mới/6 persistence hồi quy/18 tooling PASS. Release22/nativeSave kiểm đầu ra PASS theo scope. **Đã cài và mở bản22 tại `/Applications/PhotoAxis.app`; giữ backup21.** [Hướng dẫn Lưu](docs/HUONG_DAN_LUU_DUNG_DINH_DANG.md) · [Báo cáo bản22](docs/bao-cao/LUU_DUNG_DINH_DANG_2026-10-11.md). Gói thiết yếu T01–T03 giữ nguyên: vùng chọn đa giác, mặt nạ lớp, Curves, cân bằng trắng, làm nét và mẫu Bảng ảnh. [Hướng dẫn công cụ](docs/HUONG_DAN_CONG_CU_THIET_YEU.md).

Các tiện ích đang dùng là **OCR tiếng Việt, Bảng ảnh, Làm mờ/che và Ảnh thẻ** trên ảnh đang mở. Những chức năng điều tra rộng trước đây đã được bỏ khỏi giao diện theo yêu cầu người dùng. [Hướng dẫn OCR/Bảng ảnh/bảo mật](docs/HUONG_DAN_OCR_BANG_ANH_BAO_MAT.md), [Scan](docs/HUONG_DAN_SCAN.md), [Brush/Clone](docs/HUONG_DAN_BRUSH_CLONE.md), [Ảnh thẻ](docs/HUONG_DAN_ANH_THE.md), [In](docs/HUONG_DAN_IN.md), [Cài đặt](docs/HUONG_DAN_CAI_DAT.md).

`.paxis` giữ layer editable và nguồn ảnh nhúng. Reader hỗ trợ schema 1–6; schema 6 dành cho payload mới của gói thiết yếu. PNG/JPEG/HEIC/PDF là đầu ra đã tổng hợp. Lưu ảnh ghi đè tệp đang mở theo yêu cầu đã duyệt; dùng Lưu thành .paxis để giữ lớp editable. Mặt nạ giữ nguồn trong dự án; dùng đầu ra đã rà soát để chia sẻ thông tin cần bảo mật.

**Chưa đủ điều kiện phát hành stable public (`releaseReady=false`).** Kiểm thử tự động, benchmark và native có bằng chứng theo phạm vi; synthetic Telex build21 còn FAIL chưa giải quyết, hai ca Telex build22 SKIP do host không kích hoạt được bộ gõ; một fixture chân dung có provenance đã chạy Vision PASS, các gate máy đích/IME thật/VoiceOver/máy in/tải dài hạn/nghiệm thu A01–A43/ký-notarize/cài sạch chưa đóng. Bản cài local ad-hoc không thay bộ cài public. [Tiến độ](docs/TIEN_DO_TRIEN_KHAI.md) · [Ma trận nghiệm thu](docs/MA_TRAN_NGHIEM_THU.md) · [Readiness](docs/READINESS_PUBLIC.json).

[Website Việt/Anh](https://nguyenduchai.github.io/PhotoAxis/) · [Mã nguồn](https://github.com/nguyenduchai/PhotoAxis) · [Báo lỗi](https://github.com/nguyenduchai/PhotoAxis/issues). Bản Release local22 và tài liệu chặng này chưa được push/deploy; website và các DMG lịch sử có phiên bản riêng.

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
