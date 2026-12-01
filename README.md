<div align="center">

<img src="docs/images/viephoto-icon.png" width="128" height="128" alt="Biểu tượng ViePhoto">

# ViePhoto

**Ứng dụng chỉnh sửa ảnh native cho macOS: gọn nhẹ, chạy offline, giao diện Liquid Glass, tiếng Việt và tiếng Anh.**

![macOS 14+](https://img.shields.io/badge/macOS-14%2B-111?logo=apple)
![Swift 6](https://img.shields.io/badge/Swift-6-F05138?logo=swift&logoColor=white)
![AppKit · Metal · Core Image](https://img.shields.io/badge/AppKit%20%C2%B7%20Metal%20%C2%B7%20Core%20Image-native-0A84FF)
![License GPL-3.0](https://img.shields.io/badge/license-GPL--3.0-blue)

[Website](https://nguyenduchai.github.io/PhotoAxis/) · [Hướng dẫn](#hướng-dẫn-sử-dụng) · [Build từ mã nguồn](#build-từ-mã-nguồn) · [Báo lỗi](https://github.com/nguyenduchai/PhotoAxis/issues)

</div>

<p align="center">
  <img src="docs/images/khong-gian-lam-viec.jpg" width="860" alt="Không gian làm việc của ViePhoto: rail công cụ bên trái, canvas ở giữa, bảng Thuộc tính với Đường cong và Lớp bên phải">
</p>

## Giới thiệu

ViePhoto là trình chỉnh ảnh viết hoàn toàn bằng AppKit, Metal và Core Image cho Mac Apple Silicon. Mọi xử lý diễn ra trên máy:

- không cần tài khoản;
- không có cloud hay telemetry;
- không dùng AI sinh ảnh.

App phục vụ các việc thường ngày với ảnh: chỉnh màu và ánh sáng, ghép lớp, cắt và nắn ảnh, viết chữ, làm sạch bản scan, che thông tin nhạy cảm, đọc chữ tiếng Việt, làm ảnh thẻ, xếp nhiều ảnh lên trang A4 và in.

> **Trạng thái:** bản phát triển `1.0.0 (31)`, ký ad-hoc để chạy trên máy cá nhân. Chưa có bộ cài công khai đã ký và notarize (`releaseReady=false`).

## Tính năng

| Nhóm | Có gì |
|---|---|
| **Trang chủ** | Tạo nhanh theo cỡ có sẵn (Vuông, 16:9, 9:16, A4 300 PPI, Tùy chỉnh), danh sách Gần đây có ảnh thu nhỏ, lối vào nhanh các tiện ích. Kéo thả ảnh hoặc dán từ bộ nhớ tạm. |
| **Công cụ** | Di chuyển, vùng chọn (chữ nhật, elip, đa giác), cắt xén và cắt xén phối cảnh, cọ, tẩy, đóng dấu sao chép, lấy mẫu màu, văn bản, hình (chữ nhật, elip, đường thẳng), bàn tay, thu phóng. |
| **Lớp** | Nhiều lớp ảnh, chữ, hình và nét vẽ; độ mờ, khóa, ẩn/hiện, biến đổi, mặt nạ lớp. Lịch sử Hoàn tác/Làm lại đầy đủ. |
| **Điều chỉnh ảnh** | Phơi sáng, độ sáng, tương phản, bão hòa, nhiệt độ màu, sắc xanh/lục, Levels, Đường cong RGB có histogram, làm nét. So sánh trước/sau. |
| **Tiện ích** | **OCR tiếng Việt**, **Bảng ảnh** (nhiều ảnh trên A4, xuất PDF/PNG), **Làm mờ/che** vùng nhạy cảm, **Ảnh thẻ** (tách nền, cắt đúng cỡ), **Xử lý bản scan** (nhận diện mép trang, chỉnh nghiêng, làm trắng nền, nắn trang cong). |
| **Tệp** | Mở PNG, JPEG, HEIC, HEIF. Dự án `.viephoto` giữ nguyên lớp và ảnh gốc nhúng; tệp `.paxis` từ PhotoAxis vẫn mở được. Xuất PNG, JPEG, HEIC. In có xem trước. Tự lưu bản khôi phục. |
| **Giao diện** | Liquid Glass trên macOS 26 trở lên; hiệu ứng mờ cùng bố cục trên macOS 14–25. Sáng/tối theo hệ thống, tiếng Việt và tiếng Anh. Kích thước và khoảng cách được kiểm bằng test tự động. |

## Hướng dẫn sử dụng

- [Công cụ cơ bản](docs/HUONG_DAN_CONG_CU_CO_BAN.md) và [công cụ thiết yếu](docs/HUONG_DAN_CONG_CU_THIET_YEU.md): lớp, vùng chọn, Curves, cân bằng trắng, làm nét.
- [Cọ và đóng dấu sao chép](docs/HUONG_DAN_BRUSH_CLONE.md)
- [OCR, Bảng ảnh và Làm mờ/che](docs/HUONG_DAN_OCR_BANG_ANH_BAO_MAT.md)
- [Ảnh thẻ](docs/HUONG_DAN_ANH_THE.md) · [Xử lý bản scan](docs/HUONG_DAN_SCAN.md) · [In](docs/HUONG_DAN_IN.md)
- [Lưu đúng định dạng](docs/HUONG_DAN_LUU_DUNG_DINH_DANG.md) · [Cài đặt](docs/HUONG_DAN_CAI_DAT.md)

## Build từ mã nguồn

**Cần có:**

- Mac Apple Silicon.
- Xcode 26 trở lên để có Liquid Glass. Xcode 16.4 vẫn build được, với hiệu ứng mờ thay thế.
- Python 3 để chạy các script kiểm tra.
- Không cần thư viện ngoài hay tài khoản Apple Developer.

```bash
./scripts/check.sh            # kiểm project, chuỗi VI/EN, build Debug và chạy toàn bộ test
./scripts/benchmark.sh        # đo hiệu năng trên bản Release
./scripts/build.sh Release    # build ViePhoto.app (ký ad-hoc)
```

App build xong nằm ở `~/Library/Developer/ViePhotoBuilds/<mã>/DerivedData/Build/Products/Release/ViePhoto.app`; script in ra đường dẫn chính xác. Chi tiết, kể cả quy trình cài vào `/Applications`, ở [Hướng dẫn build](docs/HUONG_DAN_BUILD.md).

## Cấu trúc thư mục

```text
Sources/ViePhotoCore    Mô hình tài liệu, hình học, định dạng dự án (không phụ thuộc AppKit)
Sources/ViePhotoApp     Ứng dụng: giao diện AppKit, renderer Metal/Core Image, tiện ích, bản dịch
Tests/                  Test Core, test app (XCTest) và test công cụ phát hành (Python)
Fixtures/               Ảnh thử tự tạo, không dùng tài nguyên bên ngoài
scripts/                Build, kiểm tra, benchmark, tạo project, icon và website
website/                Trang giới thiệu tĩnh hai ngôn ngữ (GitHub Pages)
docs/                   Hướng dẫn, kiến trúc, định dạng tệp, ghi chú phát hành, báo cáo
```

## Tài liệu kỹ thuật

- [Kiến trúc](docs/KIEN_TRUC.md): tọa độ, lớp, cắt ghép, màu và tác vụ nền.
- Định dạng dự án: [đặc tả](docs/DINH_DANG_PAXIS.md) và [hợp đồng dữ liệu](docs/HOP_DONG_DU_LIEU_PAXIS.md).
- [Ghi chú phát hành](docs/RELEASE_NOTES.md) · [Vấn đề đã biết](docs/KNOWN_ISSUES.md)
- [Phát hành](docs/HUONG_DAN_PHAT_HANH.md) · [Runbook](docs/RUNBOOK_PHAT_HANH.md) · [Website](website/README.md)
- [Thành phần và giấy phép](docs/THANH_PHAN_VA_GIAY_PHEP.md) · [Ảnh thử](Fixtures/README.md)
- [Báo cáo phát triển theo từng build](docs/bao-cao/README.md)

## Lịch sử

Trước ngày 20/11/2026, ứng dụng mang tên **PhotoAxis** (build 1–27). Các báo cáo cũ giữ tên đó như lúc viết. Kho GitHub và website hiện vẫn dùng địa chỉ `PhotoAxis`.

## Giấy phép

Phát hành theo [GNU GPL phiên bản 3](LICENSE) (GPL-3.0-only). Copyright © 2026 ViePhoto contributors. Phần mềm được cung cấp không kèm bảo đảm. Framework hệ thống và tài nguyên bên ngoài tuân theo điều khoản của chủ sở hữu tương ứng.
