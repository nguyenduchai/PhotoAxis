<div align="center">

<img src="docs/images/viephoto-icon.png" width="128" height="128" alt="Biểu tượng ViePhoto">

# ViePhoto

**Trình chỉnh ảnh native cho macOS: gọn nhẹ, chạy hoàn toàn offline, giao diện Liquid Glass, tiếng Việt và tiếng Anh.**

[![Tải về](https://img.shields.io/badge/T%E1%BA%A3i%20v%E1%BB%81-ViePhoto%201.0.0%20(32)-0A84FF?logo=apple&logoColor=white)](https://github.com/nguyenduchai/PhotoAxis/releases)
![macOS 14+](https://img.shields.io/badge/macOS-14%2B-111?logo=apple)
![Apple Silicon](https://img.shields.io/badge/Apple%20Silicon-arm64-555)
![Swift 6](https://img.shields.io/badge/Swift-6-F05138?logo=swift&logoColor=white)
![License GPL-3.0](https://img.shields.io/badge/license-GPL--3.0-blue)

[Tải về](#tải-về-và-cài-đặt) · [Tính năng](#tính-năng) · [Hướng dẫn](#hướng-dẫn-sử-dụng) · [Build từ mã nguồn](#build-từ-mã-nguồn) · [Báo lỗi](https://github.com/nguyenduchai/PhotoAxis/issues)

</div>

<p align="center">
  <img src="docs/images/khong-gian-lam-viec.jpg" width="860" alt="Không gian làm việc ViePhoto: rail công cụ bên trái, canvas ở giữa, bảng Thuộc tính với Đường cong và Lớp bên phải">
</p>

## Giới thiệu

ViePhoto là trình chỉnh ảnh viết bằng AppKit, Metal và Core Image cho Mac Apple Silicon. Ảnh của bạn ở yên trên máy:

- không cần tài khoản;
- không gửi ảnh lên cloud;
- không có telemetry;
- không dùng AI sinh ảnh.

App gom các việc hay làm với ảnh vào một cửa sổ: chỉnh màu và ánh sáng, ghép lớp, cắt và nắn, viết chữ, làm sạch bản scan, che thông tin nhạy cảm, đọc chữ tiếng Việt, làm ảnh thẻ, xếp nhiều ảnh lên trang A4 và in.

## Tải về và cài đặt

1. Vào trang [Releases](https://github.com/nguyenduchai/PhotoAxis/releases) và tải **`ViePhoto-1.0.0-32.dmg`**. Cần Mac Apple Silicon (M1 trở lên) chạy macOS 14 Sonoma trở lên.
2. Mở tệp DMG và kéo **ViePhoto** vào thư mục **Applications**.
3. **Mở lần đầu:** bản này ký ad-hoc, chưa được Apple notarize, nên macOS sẽ báo không kiểm tra được nhà phát triển. Làm một lần như sau:
   - Mở ViePhoto. Khi macOS chặn, bấm **Xong**.
   - Vào **Cài đặt hệ thống › Quyền riêng tư & Bảo mật**, kéo xuống mục Bảo mật, bấm **Vẫn mở** (Open Anyway) cạnh dòng ViePhoto, rồi xác nhận.
   - Hoặc chạy lệnh này trong Terminal:

     ```bash
     xattr -dr com.apple.quarantine /Applications/ViePhoto.app
     ```

Các lần sau ViePhoto mở bình thường. Mỗi bản phát hành kèm tệp `.sha256` để đối chiếu checksum:

```bash
shasum -a 256 -c ViePhoto-1.0.0-32.dmg.sha256
```

## Tính năng

| Nhóm | Có gì |
|---|---|
| 🏠 **Trang chủ** | Tạo nhanh theo cỡ có sẵn (Vuông, 16:9, 9:16, A4 300 PPI, Tùy chỉnh), danh sách Gần đây có ảnh thu nhỏ, lối vào nhanh các tiện ích. Kéo thả ảnh hoặc dán từ bộ nhớ tạm. |
| 🛠 **Công cụ** | Di chuyển, vùng chọn (chữ nhật, elip, đa giác), cắt xén và cắt xén phối cảnh, cọ, tẩy, đóng dấu sao chép, lấy mẫu màu, văn bản, hình (chữ nhật, elip, đường thẳng), bàn tay, thu phóng. |
| 🗂 **Lớp** | Lớp ảnh, chữ, hình và nét vẽ; độ mờ, khóa, ẩn/hiện, biến đổi, mặt nạ lớp. Hoàn tác/Làm lại theo lịch sử. |
| 🎨 **Điều chỉnh ảnh** | Phơi sáng, độ sáng, tương phản, bão hòa, nhiệt độ màu, sắc xanh/lục, Levels, Đường cong RGB có histogram, làm nét. Xem nhanh trước/sau. |
| 🧰 **Tiện ích** | **OCR tiếng Việt**, **Bảng ảnh** (nhiều ảnh trên A4, xuất PDF/PNG), **Làm mờ/che** vùng nhạy cảm, **Ảnh thẻ** (tách nền, cắt đúng cỡ), **Xử lý bản scan** (nhận diện mép trang, chỉnh nghiêng, làm trắng nền, nắn trang cong). |
| 💾 **Tệp** | Mở PNG, JPEG, HEIC, HEIF. Dự án `.viephoto` giữ nguyên lớp và ảnh gốc nhúng; tệp `.paxis` từ PhotoAxis vẫn mở được. Xuất PNG, JPEG, HEIC. In có xem trước. Tự lưu bản khôi phục khi app thoát đột ngột. |
| ✨ **Giao diện** | Liquid Glass trên macOS 26 trở lên; hiệu ứng mờ với bố cục giống hệt trên macOS 14–25. Sáng/tối theo hệ thống. Tiếng Việt và tiếng Anh. |

## Hướng dẫn sử dụng

| Chủ đề | Tài liệu |
|---|---|
| Lớp, vùng chọn, Levels | [Công cụ cơ bản](docs/HUONG_DAN_CONG_CU_CO_BAN.md) |
| Curves, cân bằng trắng, làm nét, mặt nạ | [Công cụ thiết yếu](docs/HUONG_DAN_CONG_CU_THIET_YEU.md) |
| Cọ, tẩy, đóng dấu sao chép | [Cọ và Clone](docs/HUONG_DAN_BRUSH_CLONE.md) |
| OCR, Bảng ảnh, Làm mờ/che | [Tiện ích](docs/HUONG_DAN_OCR_BANG_ANH_BAO_MAT.md) |
| Ảnh thẻ · Bản scan · In | [Ảnh thẻ](docs/HUONG_DAN_ANH_THE.md) · [Scan](docs/HUONG_DAN_SCAN.md) · [In](docs/HUONG_DAN_IN.md) |
| Lưu và định dạng tệp · Cài đặt | [Lưu đúng định dạng](docs/HUONG_DAN_LUU_DUNG_DINH_DANG.md) · [Cài đặt](docs/HUONG_DAN_CAI_DAT.md) |

## Build từ mã nguồn

**Cần có:**

- Mac Apple Silicon.
- Xcode 26 trở lên để có Liquid Glass; Xcode 16.4 vẫn build được, dùng hiệu ứng mờ thay thế.
- Python 3.
- Không cần thư viện ngoài hay tài khoản Apple Developer.

```bash
./scripts/check.sh            # kiểm project, chuỗi VI/EN, build Debug và chạy toàn bộ test
./scripts/benchmark.sh        # đo hiệu năng trên bản Release
./scripts/build.sh Release    # build ViePhoto.app (ký ad-hoc)
./scripts/make-dmg.sh         # đóng gói DMG có kiểm tra và tệp checksum
```

Bản build và DMG nằm trong `~/Library/Developer/ViePhotoBuilds/<mã>/`; script in ra đường dẫn chính xác. Xem thêm [Hướng dẫn build](docs/HUONG_DAN_BUILD.md) và [Phát hành](docs/HUONG_DAN_PHAT_HANH.md), gồm cả cách ký Developer ID và notarize khi có chứng thư.

## Cấu trúc thư mục

```text
Sources/ViePhotoCore    Mô hình tài liệu, hình học, định dạng dự án (không phụ thuộc AppKit)
Sources/ViePhotoApp     Ứng dụng: giao diện AppKit, renderer Metal/Core Image, tiện ích, bản dịch
Tests/                  Test Core, test app (XCTest) và test script (Python)
Fixtures/               Ảnh thử tự tạo, không dùng tài nguyên bên ngoài
scripts/                Build, kiểm tra, benchmark, đóng gói DMG, tạo project và icon
docs/                   Hướng dẫn, kiến trúc, định dạng tệp, ghi chú phát hành, báo cáo
```

## Tài liệu kỹ thuật

- [Kiến trúc](docs/KIEN_TRUC.md): tọa độ, lớp, cắt ghép, màu, tác vụ nền.
- Định dạng dự án: [đặc tả](docs/DINH_DANG_PAXIS.md) và [hợp đồng dữ liệu](docs/HOP_DONG_DU_LIEU_PAXIS.md).
- [Ghi chú phát hành](docs/RELEASE_NOTES.md) · [Vấn đề đã biết](docs/KNOWN_ISSUES.md)
- [Thành phần và giấy phép](docs/THANH_PHAN_VA_GIAY_PHEP.md) · [Ảnh thử](Fixtures/README.md) · [Báo cáo theo từng build](docs/bao-cao/README.md)

## Lịch sử

Trước ngày 20/11/2026, ứng dụng mang tên **PhotoAxis** (build 1–27). Các báo cáo cũ giữ tên đó như lúc viết. Kho GitHub hiện vẫn dùng địa chỉ `nguyenduchai/PhotoAxis`.

## Giấy phép

Phát hành theo [GNU GPL phiên bản 3](LICENSE) (GPL-3.0-only). Copyright © 2026 ViePhoto contributors. Phần mềm được cung cấp không kèm bảo đảm. Framework hệ thống và tài nguyên bên ngoài tuân theo điều khoản của chủ sở hữu tương ứng.
