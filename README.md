<div align="center">

<img src="docs/images/app-icon.png" width="128" alt="Biểu tượng ViePhoto">

# ViePhoto

**Trình chỉnh ảnh native cho macOS — chỉnh màu, ghép lớp, cắt nắn phối cảnh, OCR tiếng Việt, ảnh thẻ và bản scan, chạy hoàn toàn trên máy.**

![Phiên bản](https://img.shields.io/badge/phi%C3%AAn%20b%E1%BA%A3n-1.0.0%20(build%2032)-blue)
![macOS](https://img.shields.io/badge/macOS-14%2B-black?logo=apple)
![Apple Silicon](https://img.shields.io/badge/Apple%20Silicon-arm64-555)
![Swift](https://img.shields.io/badge/Swift%206-AppKit%20%C2%B7%20Metal-orange?logo=swift)
![Kiểm thử](https://img.shields.io/badge/ki%E1%BB%83m%20th%E1%BB%AD-278%20PASS-brightgreen)
![Ngôn ngữ](https://img.shields.io/badge/giao%20di%E1%BB%87n-Ti%E1%BA%BFng%20Vi%E1%BB%87t%20%7C%20English-lightgrey)
![Giấy phép](https://img.shields.io/badge/gi%E1%BA%A5y%20ph%C3%A9p-GPL--3.0-blue)

[**⬇️ Tải ViePhoto cho macOS**](https://github.com/nguyenduchai/ViePhoto/releases)

<img src="docs/images/trang-chu.jpg" width="820" alt="Trang chủ ViePhoto: Tạo nhanh, Gần đây và Tiện ích">

</div>

---

## Tải về và cài đặt

1. Tải tệp `ViePhoto-<phiên bản>-<build>.dmg` tại [Releases](https://github.com/nguyenduchai/ViePhoto/releases).
2. Mở DMG, kéo **ViePhoto** vào thư mục **Applications**.
3. Mở ViePhoto lần đầu. Vì ứng dụng được ký ad-hoc và chưa notarize với Apple, macOS sẽ báo không xác minh được nhà phát triển. Bấm **Xong**, rồi vào **Cài đặt hệ thống → Quyền riêng tư & Bảo mật**, cuộn xuống và bấm **Vẫn mở** cạnh dòng ViePhoto. Từ lần sau ứng dụng mở bình thường.

   Hoặc gỡ cờ cách ly bằng Terminal:

   ```bash
   xattr -dr com.apple.quarantine /Applications/ViePhoto.app
   ```

4. Đối chiếu checksum (tùy chọn):

   ```bash
   shasum -a 256 -c ViePhoto-1.0.0-32.dmg.sha256
   ```

> [!NOTE]
> Bản phát hành chạy trên **macOS 14 trở lên, máy Mac Apple Silicon**. Liquid Glass có trên macOS 26; macOS 14–25 dùng hiệu ứng mờ với cùng bố cục.

## Giới thiệu

ViePhoto gom các việc hay làm với ảnh vào một cửa sổ: chỉnh màu và ánh sáng, ghép lớp, cắt và nắn phối cảnh, viết chữ, làm sạch bản scan, che thông tin nhạy cảm, đọc chữ tiếng Việt, làm ảnh thẻ, xếp nhiều ảnh lên trang A4 và in. Ứng dụng viết bằng AppKit, Metal và Core Image, không dùng thư viện bên ngoài.

Ảnh của bạn ở yên trên máy: **không tài khoản, không gửi ảnh lên mạng, không telemetry, không AI sinh ảnh**. OCR, tách nền và gợi ý gương mặt dùng Vision của macOS ngay trên thiết bị.

<p align="center">
  <img src="docs/images/khong-gian-lam-viec.jpg" width="820" alt="Không gian làm việc ViePhoto: thanh công cụ bên trái, canvas ở giữa, bảng Thuộc tính với Đường cong & Levels và Lớp bên phải">
</p>

## Tính năng chính

| | Tính năng | Mô tả |
|---|---|---|
| 🏠 | **Trang chủ** | Tạo nhanh theo cỡ có sẵn (Vuông, 16:9, 9:16, A4 300 PPI, Tùy chỉnh), danh sách Gần đây có ảnh thu nhỏ, lối vào nhanh các tiện ích; kéo thả hoặc dán ảnh |
| 🛠️ | **Bộ công cụ** | Di chuyển, vùng chọn chữ nhật/elip/đa giác, cắt xén và cắt xén phối cảnh, cọ, tẩy, đóng dấu sao chép, lấy mẫu màu, văn bản, hình, bàn tay, thu phóng |
| 🗂️ | **Lớp và mặt nạ** | Lớp ảnh, chữ, hình và nét vẽ; độ mờ, khóa, ẩn/hiện, biến đổi; mặt nạ lớp ảnh vẽ bằng cọ; Hoàn tác/Làm lại theo Lịch sử |
| 🎨 | **Điều chỉnh ảnh** | Phơi sáng, độ sáng, tương phản, bão hòa, nhiệt độ màu, sắc xanh/lục, Levels, Đường cong RGB có histogram, làm nét; xem nhanh trước/sau |
| 🔤 | **OCR tiếng Việt** | Đọc chữ toàn ảnh hoặc một vùng, sửa kết quả, sao chép hoặc lưu TXT |
| 🧾 | **Bảng ảnh** | 1/2/4/6 ảnh trên trang A4 dọc/ngang, chú thích, tiêu đề, mẫu bố cục; xuất PDF/PNG 300 PPI hoặc in |
| 🕶️ | **Làm mờ/che** | Che đen, làm mờ, khảm ô vuông cho vùng nhạy cảm; gợi ý vùng gương mặt trên máy |
| 🪪 | **Ảnh thẻ** | Tách nền tự động hoặc theo phông xanh, đổi nền, tạo tài liệu 3×4 / 4×6 cm đúng 300 PPI |
| 📄 | **Xử lý bản scan** | Nhận diện mép trang, căn thẳng chữ, làm trắng nền, đen trắng thích nghi, nắn trang cong, chuẩn hóa A4/Letter |
| 🖨️ | **In** | Vừa vùng in hoặc kích thước thực theo PPI, nhiều ảnh trên trang, dấu cắt, lưu PDF |
| 💾 | **Lưu an toàn** | ⌘S ghi lại đúng định dạng đang mở; dự án `.viephoto` giữ lớp và ảnh gốc; ghi qua tệp tạm; tự lưu bản khôi phục |
| 🌐 | **Song ngữ** | Tiếng Việt / English / Theo hệ thống; sáng/tối theo macOS; Liquid Glass trên macOS 26 |

<p align="center">
  <img src="docs/images/cai-dat.jpg" width="640" alt="Cửa sổ Cài đặt của ViePhoto: Giao diện, Không gian, Công cụ, Tệp & Phục hồi, Xuất & In, Phím tắt">
</p>

## Định dạng hỗ trợ

| Định dạng | Mở | Lưu (⌘S) | Xuất |
|---|---|---|---|
| PNG | ✓ | ✓ giữ trong suốt | ✓ |
| JPEG | ✓ | ✓ | ✓ |
| HEIC / HEIF | ✓ | ✓ (bộ mã hóa HEIC) | ✓ |
| `.viephoto` (dự án) | ✓ | ✓ giữ lớp, mặt nạ, tham số | — |
| `.paxis` (dự án PhotoAxis cũ) | ✓ | ✓ | — |
| PDF | — | — | ✓ từ Bảng ảnh và In |

> [!NOTE]
> PNG/JPEG/HEIC là ảnh đã gộp, không giữ lớp khi mở lại. Đầu ra là sRGB 8-bit, không sao chép GPS/EXIF nguồn. Dự án `.viephoto` giữ nguyên ảnh nguồn nhúng, nên khi chia sẻ hãy gửi ảnh hoặc PDF đã xuất.

## Build từ mã nguồn

### Yêu cầu

- Mac Apple Silicon
- Xcode 26 trở lên (SDK macOS 26)
- Python 3
- Không cần thư viện ngoài hay tài khoản Apple Developer

### Build

Mở `ViePhoto.xcodeproj` và chọn scheme **ViePhoto**, hoặc dùng script:

```bash
./scripts/build.sh Release
```

Bản build nằm trong `~/Library/Developer/ViePhotoBuilds/<mã>/` (ngoài repo); script in ra đường dẫn chính xác. Đặt `VIEPHOTO_BUILD_ROOT` để dùng thư mục khác. Bản build ký ad-hoc.

Project được sinh bởi `scripts/generate-project.py`. Khi thêm hoặc xóa tệp Swift, chạy lại generator thay vì sửa `project.pbxproj` bằng tay:

```bash
python3 scripts/generate-project.py
```

## Kiểm thử

Bản build 31–32 đạt **278 PASS / 10 SKIP / 0 FAIL** trên 288 ca tự động:

| Bộ kiểm thử | Số ca | Lệnh |
|---|---:|---|
| Toàn bộ (project, chuỗi, build Debug, Core + App) | — | `./scripts/check.sh` |
| Core: mô hình, hình học, định dạng dự án | 27 | (trong `check.sh`) |
| App: giao diện AppKit, renderer, lưu/xuất, tiện ích | 261 (251 PASS, 10 SKIP) | (trong `check.sh`) |
| Hiệu năng Release | 6 | `./scripts/benchmark.sh` |
| Chuỗi giao diện VI/EN | 753 khóa | `python3 scripts/check-localization.py` |
| Project khớp generator | — | `python3 scripts/generate-project.py --check` |
| Script kiểm thử | — | `python3 -m unittest discover -s Tests/ReleaseTooling` |

Các ca SKIP gồm benchmark chỉ chạy khi gọi riêng, bộ gõ Telex khi máy không có nguồn Telex, và bố cục 1440×900 khi màn hình đang thu phóng. Test App chạy trong `ViePhoto.app` nên cần phiên macOS có giao diện. Fixture tự tạo bằng `scripts/generate-fixtures.swift`, không dùng ảnh người dùng.

## Cấu trúc dự án

```text
ViePhoto/
├── Sources/
│   ├── ViePhotoCore/            Mô hình tài liệu và hình học (không phụ thuộc AppKit)
│   └── ViePhotoApp/
│       ├── main.swift, AppDelegate.swift   Điểm vào, menu, mở tệp
│       ├── NativeWorkspace/     Cửa sổ, canvas, thanh công cụ, bảng phải, trang chủ, Cài đặt, In
│       ├── Commands/            Lệnh chỉnh sửa, Undo, lưu/mở dự án, xuất, khôi phục
│       ├── Renderer/            Metal/Core Image, cache, tách nền
│       ├── Tools/               Danh sách công cụ, phím tắt, icon vector
│       ├── Utilities/           OCR, Bảng ảnh, Ảnh thẻ
│       ├── Scan/                Xử lý bản scan
│       ├── Localization/        Chuỗi giao diện vi.lproj, en.lproj
│       └── Resources/           Icon ứng dụng
├── Tests/
│   ├── ViePhotoCoreTests/       Swift Testing cho Core
│   ├── ViePhotoAppTests/        XCTest chạy trong app
│   └── ReleaseTooling/          Test cho scripts/check.sh
├── Fixtures/                    Ảnh thử tự tạo
├── Config/                      xcconfig và Info.plist
├── scripts/                     Build, kiểm thử, benchmark, chốt build và phát hành DMG, đẩy GitHub, sinh project, icon và fixture
├── docs/
│   ├── HuongDanSuDung.md        Hướng dẫn sử dụng
│   ├── KIEN_TRUC.md             Kiến trúc
│   ├── DINH_DANG_PAXIS.md       Định dạng dự án
│   ├── RELEASE_NOTES.md         Ghi chú phát hành
│   ├── KNOWN_ISSUES.md          Vấn đề đã biết
│   ├── bao-cao/                 Báo cáo triển khai qua các build
│   └── images/                  Hình minh họa
├── AGENTS.md                    Quy ước build, phát hành và dọn dẹp
├── LICENSE                      GPL-3.0
└── ViePhoto.xcodeproj           Scheme ViePhoto và ViePhotoBenchmark
```

## Phát hành và dọn dẹp

Chi tiết trong [AGENTS.md](AGENTS.md):

1. Mỗi thay đổi hoàn chỉnh được commit và đẩy ngay lên GitHub:

   ```bash
   python3 scripts/push-github.py -m "Tiêu đề commit"
   ```

2. Chốt build: tăng `CURRENT_PROJECT_VERSION` trong `Config/Base.xcconfig`, viết mục mới trong `docs/RELEASE_NOTES.md`, chạy `./scripts/check.sh`, đẩy lên, rồi:

   ```bash
   python3 scripts/finalize-build.py
   ```

   Script build Release sạch, thay `/Applications/ViePhoto.app` (bản cũ vào Thùng rác, không giữ bản sao lưu), đóng DMG có kiểm tra (`hdiutil verify`, chữ ký, số build) từ đúng bản đã cài, phát hành lên GitHub Releases với tag `v<phiên bản>-build.<build>`, rồi dọn bản build tạm và DerivedData. Thêm `--dry-run` để chỉ build và đóng DMG thử.

3. Khi có chứng thư Developer ID, `make-dmg.sh` ký, notarize và staple.

## Tài liệu

- 📘 [Hướng dẫn sử dụng](docs/HuongDanSuDung.md)
- 🧱 [Kiến trúc](docs/KIEN_TRUC.md): tọa độ, lớp, cắt ghép, màu, tác vụ nền
- 📦 Định dạng dự án: [đặc tả](docs/DINH_DANG_PAXIS.md) · [hợp đồng dữ liệu](docs/HOP_DONG_DU_LIEU_PAXIS.md)
- 📝 [Ghi chú phát hành](docs/RELEASE_NOTES.md) · ⚠️ [Vấn đề đã biết](docs/KNOWN_ISSUES.md)
- ⚖️ [Thành phần và giấy phép](docs/THANH_PHAN_VA_GIAY_PHEP.md) · 🧪 [Ảnh thử](Fixtures/README.md)
- 🗃️ [Báo cáo theo từng build](docs/bao-cao/README.md), mới nhất: [Gỡ tính năng ít dùng (31)](docs/bao-cao/GO_TINH_NANG_IT_DUNG_2026-11-30.md) · [Đổi tên ViePhoto (30)](docs/bao-cao/DOI_TEN_VIEPHOTO_2026-11-20.md) · [Liquid Glass (26)](docs/bao-cao/LIQUID_GLASS_2026-11-19.md) · [Đánh giá giao diện và thuật toán (24)](docs/bao-cao/DANH_GIA_GIAO_DIEN_THUAT_TOAN_2026-11-12.md)

## Lịch sử phiên bản

| Build | Ngày | Nội dung chính |
|---|---|---|
| **32** | 02/12/2026 | Bản đầu tiên trên GitHub Releases (DMG); gỡ GitHub Pages; dọn repo |
| 31 | 30/11/2026 | Gỡ tính năng ít dùng: scan hàng loạt, thiết lập chỉnh ảnh đã lưu, menu Văn bản, trang Hiệu năng… |
| 30 | 19–20/11/2026 | Đổi tên **PhotoAxis → ViePhoto**, định dạng `.viephoto`, trang chủ mới, rà bố cục |
| 24–26 | 12–19/11/2026 | Đánh giá và tối ưu giao diện/thuật toán, chỉnh Bảng ảnh, giao diện Liquid Glass |
| 21–23 | 11–14/10/2026 | Sửa vùng chọn, Lưu đúng định dạng đang mở, tối ưu mở tệp |
| 13–20 | 07–11/10/2026 | Workspace hợp nhất, ảnh thẻ, In, Cài đặt mới, công cụ thiết yếu (đa giác, mặt nạ, Curves) |
| 10–12 | 05–06/10/2026 | OCR, Bảng ảnh, Làm mờ/che; tối ưu hiệu năng; công cụ cơ bản (tẩy, Levels, vùng chọn) |
| 3–9 | 03–04/10/2026 | Bản chuẩn bị, xử lý scan, workspace tích hợp, cọ và Clone, thước, Cài đặt |

> Kho GitHub đổi tên từ `PhotoAxis` thành `ViePhoto` ngày 02/12/2026; địa chỉ cũ tự chuyển hướng. Báo cáo và ghi chú trước build 30 giữ tên PhotoAxis như lịch sử.

## Giấy phép

Phát hành theo [GNU GPL phiên bản 3](LICENSE) (GPL-3.0-only). Copyright © 2026 ViePhoto contributors. Phần mềm được cung cấp không kèm bảo đảm. Framework hệ thống và tài nguyên bên ngoài tuân theo điều khoản của chủ sở hữu tương ứng.
