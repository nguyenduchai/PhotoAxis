# ViePhoto

Ứng dụng chỉnh sửa ảnh **native trên macOS**, dành cho xử lý tài liệu scan, chỉnh ảnh, OCR tiếng Việt, che thông tin, lập bảng ảnh, ảnh thẻ và In. Một workspace AppKit/Metal/Core Image, chạy offline; không tài khoản, cloud, telemetry hoặc AI sinh ảnh.

**Bản local hiện tại: ViePhoto 1.0.0 (31), kiểm/cài 30/11/2026, đã cài tại `/Applications/ViePhoto.app`.** Build 31 gỡ các tính năng ít dùng theo duyệt của người dùng: scan hàng loạt, thiết lập chỉnh ảnh đã lưu, lấy mẫu vùng xám, menu Văn bản, trang Hiệu năng, nhận diện `.paxcase`, bán kính và ngưỡng làm nét ([báo cáo](docs/bao-cao/GO_TINH_NANG_IT_DUNG_2026-11-30.md)). Đổi tên từ PhotoAxis sang **ViePhoto** (app, project, module, Bundle ID `local.viephoto.development`), icon Liquid Glass mới, trang chủ mới (Tạo nhanh · Gần đây · Tiện ích) trên giao diện Liquid Glass native. Dự án lưu với đuôi **`.viephoto`**; tệp `.paxis`/`.paxcase` của PhotoAxis vẫn mở được; cài đặt và bản khôi phục cũ được chuyển sang tự động. Kích thước và khoảng cách nút, icon, tên tệp đã được rà bằng test tự động (không chữ bị cắt, không control sát nhau; tên tệp dài rút gọn ở giữa). [Rà bố cục](docs/bao-cao/BO_CUC_KICH_THUOC_2026-11-20.md) · [Báo cáo đổi tên](docs/bao-cao/DOI_TEN_VIEPHOTO_2026-11-20.md) · [Trang chủ](docs/bao-cao/TRANG_CHU_2026-11-19.md) · [Liquid Glass](docs/bao-cao/LIQUID_GLASS_2026-11-19.md).

**Lịch sử local:** trước 20/11/2026 ứng dụng mang tên PhotoAxis; các build 1–27 và báo cáo/receipt lịch sử dùng tên đó (ví dụ `/Applications/PhotoAxis.app`). Quy tắc từ 10/11/2026: mỗi lần bàn giao chỉ giữ một app mới nhất đã xác minh, xóa sạch bản cũ.

Các tiện ích đang dùng là **OCR tiếng Việt, Bảng ảnh, Làm mờ/che và Ảnh thẻ** trên ảnh đang mở. Những chức năng điều tra rộng trước đây đã được bỏ khỏi giao diện theo yêu cầu người dùng. [Hướng dẫn OCR/Bảng ảnh/bảo mật](docs/HUONG_DAN_OCR_BANG_ANH_BAO_MAT.md), [Scan](docs/HUONG_DAN_SCAN.md), [Brush/Clone](docs/HUONG_DAN_BRUSH_CLONE.md), [Ảnh thẻ](docs/HUONG_DAN_ANH_THE.md), [In](docs/HUONG_DAN_IN.md), [Cài đặt](docs/HUONG_DAN_CAI_DAT.md).

`.viephoto` (trước đây `.paxis`, vẫn đọc được) giữ layer editable và nguồn ảnh nhúng. Reader hỗ trợ schema 1–6; schema 6 dành cho payload mới của gói thiết yếu. PNG/JPEG/HEIC/PDF là đầu ra đã tổng hợp. Lưu ảnh ghi đè tệp đang mở theo yêu cầu đã duyệt; dùng Lưu thành .viephoto để giữ lớp editable. Mặt nạ giữ nguồn trong dự án; dùng đầu ra đã rà soát để chia sẻ thông tin cần bảo mật.

**Chưa đủ điều kiện phát hành stable public (`releaseReady=false`).** Kiểm thử tự động, benchmark và native có bằng chứng theo phạm vi; synthetic Telex build21 còn FAIL chưa giải quyết, hai ca Telex build23 SKIP do host không kích hoạt được bộ gõ; một fixture chân dung có provenance đã chạy Vision PASS, các gate máy đích/IME thật/VoiceOver/máy in/tải dài hạn/nghiệm thu A01–A43/ký-notarize/cài sạch chưa đóng. Bản cài local ad-hoc không thay bộ cài public. [Tiến độ](docs/TIEN_DO_TRIEN_KHAI.md) · [Ma trận nghiệm thu](docs/MA_TRAN_NGHIEM_THU.md) · [Readiness](docs/READINESS_PUBLIC.json).

[Website Việt/Anh](https://nguyenduchai.github.io/PhotoAxis/) · [Mã nguồn](https://github.com/nguyenduchai/PhotoAxis) · [Báo lỗi](https://github.com/nguyenduchai/PhotoAxis/issues). Bản Release local23 và tài liệu chặng này chưa được push/deploy; website và các DMG lịch sử có phiên bản riêng.

**Giấy phép: GNU GPL phiên bản 3 (GPL-3.0-only).** Copyright (C) 2026 ViePhoto contributors. Bạn có thể phân phối lại và sửa đổi theo GNU General Public License phiên bản 3 do Free Software Foundation công bố. Phần mềm được cung cấp không có bảo đảm, kể cả bảo đảm về khả năng thương mại hoặc phù hợp một mục đích cụ thể. Xem [toàn văn LICENSE](LICENSE). Framework hệ thống và tài nguyên bên ngoài theo điều khoản của chủ sở hữu tương ứng.

Build bằng Xcode trên macOS Apple Silicon:

```sh
./scripts/check.sh
./scripts/build.sh Release
open ViePhoto.xcodeproj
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
