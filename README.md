<div align="center">

<img src="docs/images/viephoto-icon.png" width="128" alt="Biểu tượng ViePhoto">

# ViePhoto

**Trình chỉnh ảnh native cho macOS — chỉnh màu, ghép lớp, OCR tiếng Việt, ảnh thẻ, che thông tin; chạy hoàn toàn offline.**

![Phiên bản](https://img.shields.io/badge/phi%C3%AAn%20b%E1%BA%A3n-1.0.0%20(build%2032)-blue)
![macOS](https://img.shields.io/badge/macOS-14%2B-black?logo=apple)
![Swift](https://img.shields.io/badge/Swift-AppKit%20%C2%B7%20Metal-orange?logo=swift)
![Kiểm thử](https://img.shields.io/badge/ki%E1%BB%83m%20th%E1%BB%AD-280%20PASS-brightgreen)
![Ngôn ngữ](https://img.shields.io/badge/giao%20di%E1%BB%87n-Ti%E1%BA%BFng%20Vi%E1%BB%87t%20%7C%20English-lightgrey)
![Giấy phép](https://img.shields.io/badge/gi%E1%BA%A5y%20ph%C3%A9p-GPL--3.0-lightgrey)

[**⬇️ Tải ViePhoto cho macOS**](https://github.com/nguyenduchai/ViePhoto/releases/latest)

<img src="docs/images/trang-chu.jpg" width="820" alt="Trang chủ ViePhoto: Tạo nhanh, Gần đây và Tiện ích">

</div>

---

## Tải về và cài đặt

1. Tải tệp `ViePhoto-<phiên bản>.dmg` tại [Releases](https://github.com/nguyenduchai/ViePhoto/releases/latest).
2. Mở DMG, kéo **ViePhoto** vào thư mục **Applications**.
3. Mở ViePhoto lần đầu. Ứng dụng được ký ad-hoc và chưa notarize với Apple, nên macOS sẽ báo không xác minh được nhà phát triển:
   - Bấm **Xong**.
   - Vào **Cài đặt hệ thống → Quyền riêng tư & Bảo mật**, cuộn xuống và bấm **Vẫn mở** cạnh dòng ViePhoto.
   - Từ lần sau ứng dụng mở bình thường.

   Hoặc gỡ cờ cách ly bằng Terminal:

   ```bash
   xattr -dr com.apple.quarantine /Applications/ViePhoto.app
   ```

> [!NOTE]
> Bản phát hành chạy trên **macOS 14 Sonoma trở lên, máy Mac Apple Silicon** (M1 trở lên). Giao diện Liquid Glass hiện trên macOS 26; macOS 14–25 dùng hiệu ứng mờ với bố cục giống hệt. Mỗi bản phát hành có kèm tệp `.sha256` để đối chiếu.

## Giới thiệu

ViePhoto gom các việc hay làm với ảnh vào một cửa sổ: chỉnh màu và ánh sáng, ghép nhiều lớp, cắt và nắn ảnh, viết chữ, làm sạch bản scan, che thông tin nhạy cảm, đọc chữ tiếng Việt, làm ảnh thẻ, xếp nhiều ảnh lên trang A4 và in.

Ứng dụng viết bằng AppKit, Metal và Core Image. **Ảnh luôn ở trên máy:**

- không tài khoản;
- không cloud;
- không telemetry;
- không AI sinh ảnh.

Dự án `.viephoto` giữ nguyên các lớp và ảnh gốc nhúng, mở lại chỉnh tiếp được.

<p align="center">
  <img src="docs/images/khong-gian-lam-viec.jpg" width="820" alt="Không gian làm việc: rail công cụ, canvas và bảng Thuộc tính với Đường cong, Levels và Lớp">
</p>

## Tính năng chính

| | Tính năng | Mô tả |
|---|---|---|
| 🏠 | **Trang chủ** | Tạo nhanh theo cỡ có sẵn (Vuông, 16:9, 9:16, A4 300 PPI, Tùy chỉnh); Gần đây có ảnh thu nhỏ; lối vào nhanh các tiện ích; kéo thả hoặc dán ảnh |
| 🗂️ | **Lớp** | Lớp ảnh, chữ, hình, nét vẽ; độ mờ, khóa, ẩn/hiện, biến đổi, mặt nạ lớp; Hoàn tác/Làm lại theo lịch sử |
| 🛠️ | **Công cụ** | Di chuyển, vùng chọn chữ nhật/elip/đa giác, cắt xén và cắt xén phối cảnh, cọ, tẩy, đóng dấu sao chép, lấy mẫu màu, văn bản, hình, thu phóng |
| 🎨 | **Điều chỉnh ảnh** | Phơi sáng, độ sáng, tương phản, bão hòa, nhiệt độ màu, sắc xanh/lục, Levels, Đường cong RGB có histogram, làm nét; xem nhanh trước/sau |
| 🔤 | **OCR tiếng Việt** | Đọc chữ trong ảnh hoặc vùng chọn bằng Vision trên máy; sao chép hoặc lưu TXT |
| 🪪 | **Ảnh thẻ** | Tách nền tự động hoặc theo phông xanh; nền xanh, trắng, trong suốt hoặc màu tùy chọn; tạo ảnh 3×4 hoặc 4×6 cm ở 300 PPI; in nhiều ảnh trên một trang |
| 🙈 | **Làm mờ/che** | Che hoặc làm mờ vùng nhạy cảm trước khi chia sẻ; bản xuất không chứa ảnh gốc hay metadata |
| 🖼️ | **Bảng ảnh** | Xếp nhiều ảnh lên trang A4 có chú thích, xuất PDF/PNG hoặc in |
| 📄 | **Xử lý bản scan** | Nhận diện mép trang, chỉnh nghiêng theo dòng chữ, làm trắng nền, giảm nhiễu, nắn trang cong, chuẩn hóa cỡ A4/Letter |
| 💾 | **Tệp và xuất** | Mở PNG, JPEG, HEIC, HEIF; lưu đúng định dạng đã mở; dự án `.viephoto` (mở được `.paxis` cũ); xuất PNG/JPEG/HEIC; in có xem trước |
| 🛟 | **Khôi phục** | Tự lưu bản khôi phục định kỳ; mở lại công việc khi app thoát đột ngột |
| 🌐 | **Song ngữ** | Tiếng Việt / English / Theo hệ thống; sáng/tối theo macOS |

<p align="center">
  <img src="docs/images/cai-dat.jpg" width="640" alt="Cửa sổ Cài đặt của ViePhoto">
</p>

## Build từ mã nguồn

### Yêu cầu

- Mac Apple Silicon.
- Xcode 26 trở lên (macOS 26 SDK).
- Python 3.
- Không cần thư viện ngoài hay tài khoản Apple Developer.

### Build

```bash
./scripts/build.sh Release    # build ViePhoto.app, ký ad-hoc
```

Hoặc mở `ViePhoto.xcodeproj` và chọn scheme **ViePhoto**. Bản build nằm ngoài thư mục dự án, tại `~/Library/Developer/ViePhotoBuilds/<mã>/DerivedData/Build/Products/Release/ViePhoto.app`; script in ra đường dẫn chính xác. Chi tiết ở [Hướng dẫn build](docs/HUONG_DAN_BUILD.md).

## Kiểm thử

Bản build 32 đạt **280 ca tự động PASS** (10 ca bỏ qua có chủ đích, 0 FAIL):

| Bộ kiểm thử | Số ca | Lệnh |
|---|---:|---|
| Lõi (mô hình tài liệu, hình học, định dạng dự án) | 27 | `./scripts/check.sh` |
| Ứng dụng (giao diện, renderer, công cụ, tiện ích, bố cục) | 251 PASS · 10 SKIP | `./scripts/check.sh` |
| Script kiểm tra | 2 | `python3 -m unittest discover -s Tests/ReleaseTooling` |
| Hiệu năng Release | 6 | `./scripts/benchmark.sh` |
| Bản địa hóa | — | `python3 scripts/check-localization.py` (trong `check.sh`) |

`check.sh` còn kiểm project Xcode khớp mã nguồn và khóa chuỗi Việt/Anh khớp nhau. Test tự tạo ảnh thử riêng, không dùng ảnh người dùng. Repo không dùng GitHub Actions; mọi kiểm tra chạy trên máy trước khi phát hành.

## Cấu trúc dự án

```text
ViePhoto/
├── Sources/
│   ├── ViePhotoCore/              Mô hình tài liệu, hình học, định dạng dự án (không phụ thuộc AppKit)
│   └── ViePhotoApp/
│       ├── AppDelegate.swift      Điểm vào, menu, mở tệp từ Finder
│       ├── NativeWorkspace/       Cửa sổ, trang chủ, canvas, công cụ, bảng Thuộc tính, Cài đặt
│       ├── Commands/              Lệnh chỉnh sửa, lưu/mở dự án, khôi phục, chuyển dữ liệu PhotoAxis
│       ├── Renderer/              Pipeline Metal/Core Image, điều chỉnh ảnh, ảnh thẻ, che thông tin
│       ├── Utilities/             OCR, Bảng ảnh, tệp ảnh
│       ├── Scan/                  Xử lý bản scan
│       ├── Tools/                 Định nghĩa công cụ
│       ├── Localization/          L10n, vi.lproj, en.lproj
│       └── Resources/             Icon ứng dụng
├── Tests/                         Test lõi, test ứng dụng (XCTest), test script
├── Fixtures/                      Ảnh thử tự tạo
├── scripts/                       Build, kiểm tra, benchmark, đóng gói DMG, tạo project và icon
├── docs/
│   ├── HUONG_DAN_*.md             Hướng dẫn sử dụng, build và phát hành
│   ├── bao-cao/                   Báo cáo triển khai qua các build
│   └── images/                    Hình minh họa
└── ViePhoto.xcodeproj             Target ViePhoto, ViePhotoCore và test
```

## Phát hành

1. Kiểm tra và build:

   ```bash
   ./scripts/check.sh && ./scripts/benchmark.sh && ./scripts/build.sh Release
   ```

2. Đóng gói DMG. Script tự kiểm image, chữ ký và số build bên trong, và ghi `.sha256`:

   ```bash
   ./scripts/make-dmg.sh
   ```

3. Commit và đẩy mã nguồn, rồi tạo GitHub Release tag `v<phiên bản>-build.<số>` kèm DMG, SHA-256 và hướng dẫn mở lần đầu.

Bản phát hành ký ad-hoc, chưa notarize. Khi có chứng thư Developer ID, `make-dmg.sh` tự ký và notarize ([Hướng dẫn phát hành](docs/HUONG_DAN_PHAT_HANH.md)). Trên máy phát triển chỉ giữ một bản đã kiểm tại `/Applications/ViePhoto.app`; bản cũ được dọn sau mỗi lần cài.

## Tài liệu

- 📘 Hướng dẫn sử dụng:
  [Công cụ cơ bản](docs/HUONG_DAN_CONG_CU_CO_BAN.md) ·
  [Công cụ thiết yếu](docs/HUONG_DAN_CONG_CU_THIET_YEU.md) ·
  [Cọ và Clone](docs/HUONG_DAN_BRUSH_CLONE.md) ·
  [OCR, Bảng ảnh, Làm mờ/che](docs/HUONG_DAN_OCR_BANG_ANH_BAO_MAT.md) ·
  [Ảnh thẻ](docs/HUONG_DAN_ANH_THE.md) ·
  [Bản scan](docs/HUONG_DAN_SCAN.md) ·
  [In](docs/HUONG_DAN_IN.md) ·
  [Lưu đúng định dạng](docs/HUONG_DAN_LUU_DUNG_DINH_DANG.md) ·
  [Cài đặt](docs/HUONG_DAN_CAI_DAT.md)
- 🛠️ [Hướng dẫn build](docs/HUONG_DAN_BUILD.md) · [Phát hành](docs/HUONG_DAN_PHAT_HANH.md)
- 🧱 [Kiến trúc](docs/KIEN_TRUC.md) · [Định dạng dự án](docs/DINH_DANG_PAXIS.md) · [Hợp đồng dữ liệu](docs/HOP_DONG_DU_LIEU_PAXIS.md)
- 📝 [Ghi chú phát hành](docs/RELEASE_NOTES.md) · [Vấn đề đã biết](docs/KNOWN_ISSUES.md) · [Thành phần và giấy phép](docs/THANH_PHAN_VA_GIAY_PHEP.md)
- 🗃️ [Báo cáo theo build](docs/bao-cao/README.md), mới nhất:
  [Gỡ tính năng ít dùng (31)](docs/bao-cao/GO_TINH_NANG_IT_DUNG_2026-11-30.md) ·
  [Bố cục và kích thước (30)](docs/bao-cao/BO_CUC_KICH_THUOC_2026-11-20.md) ·
  [Đổi tên ViePhoto (28)](docs/bao-cao/DOI_TEN_VIEPHOTO_2026-11-20.md) ·
  [Trang chủ (27)](docs/bao-cao/TRANG_CHU_2026-11-19.md) ·
  [Liquid Glass (26)](docs/bao-cao/LIQUID_GLASS_2026-11-19.md)

## Lịch sử phiên bản

| Build | Ngày | Nội dung chính |
|---|---|---|
| **32** | 02/12/2026 | Bản phát hành đầu tiên trên GitHub Releases (DMG); dọn repo, bỏ GitHub Pages và GitHub Actions |
| 31 | 30/11/2026 | Gỡ tính năng ít dùng: scan hàng loạt, thiết lập chỉnh ảnh đã lưu, lấy mẫu vùng xám, trang Hiệu năng… |
| 30 | 20/11/2026 | Rà kích thước và khoảng cách bằng test tự động; tên tệp dài rút gọn ở giữa |
| 28–29 | 20/11/2026 | Đổi tên **PhotoAxis → ViePhoto**, định dạng `.viephoto`, icon Liquid Glass, tự chuyển dữ liệu cũ |
| 27 | 19/11/2026 | Trang chủ mới: Tạo nhanh, Gần đây, Tiện ích |
| 26 | 19/11/2026 | Giao diện Liquid Glass native |
| 24–25 | 12–19/11/2026 | Đánh giá giao diện và thuật toán, tối ưu cọ/Curves, gỡ mô-đun Điều tra |
| 21–23 | 10–12/10/2026 | Lưu đúng định dạng, tối ưu mở tệp |
| 14–20 | 07–10/10/2026 | Ảnh thẻ, In, Cài đặt mới, mặt nạ lớp, Curves, cân bằng trắng, làm nét |
| 1–13 | 09–10/2026 | Không gian làm việc native, lớp, crop phối cảnh, scan, OCR, Bảng ảnh, Làm mờ/che |

> Báo cáo trước build 28 giữ tên PhotoAxis như lịch sử.

## Giấy phép

Phát hành theo [GNU GPL phiên bản 3](LICENSE) (GPL-3.0-only). Copyright © 2026 ViePhoto contributors. Phần mềm được cung cấp không kèm bảo đảm. Framework hệ thống và tài nguyên bên ngoài tuân theo điều khoản của chủ sở hữu tương ứng.
