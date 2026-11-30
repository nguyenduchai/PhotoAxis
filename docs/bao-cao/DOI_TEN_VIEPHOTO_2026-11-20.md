# Đổi tên PhotoAxis → ViePhoto và icon Liquid Glass — 19–20/11/2026

Người dùng yêu cầu đổi tên app và project thành **ViePhoto**, chọn **"đổi toàn bộ, kể cả Bundle ID, đề xuất đuôi định dạng phù hợp khác"**, và thiết kế icon tối giản theo phong cách Liquid Glass, dùng luôn làm icon của app.

## Phạm vi đổi tên

| Thành phần | Trước | Sau |
|---|---|---|
| App / tên hiển thị | PhotoAxis.app | **ViePhoto.app**: menu, Giới thiệu, trang chủ, tiêu đề cửa sổ, chuỗi VI/EN |
| Bundle ID | `local.photoaxis.development` / `.core` | **`local.viephoto.development`** / `local.viephoto.core` |
| Project / scheme | PhotoAxis.xcodeproj; scheme PhotoAxis, PhotoAxisBenchmark | **ViePhoto.xcodeproj**; scheme ViePhoto, ViePhotoBenchmark (định danh target trong scheme tính lại theo tên mới) |
| Module / thư mục | `Sources/PhotoAxisApp`, `PhotoAxisCore`, `Tests/PhotoAxis*Tests` | `Sources/ViePhotoApp`, **`ViePhotoCore`**, `Tests/ViePhoto*Tests`. Đổi bằng `git mv`, giữ lịch sử. |
| Script, biến môi trường | `PHOTOAXIS_*`, `~/Library/Developer/PhotoAxisBuilds` | `VIEPHOTO_*`, **`~/Library/Developer/ViePhotoBuilds`** |
| Kernel Metal | `photoAxisPerspective/Scan/ScanCurve` | `viePhotoPerspective/Scan/ScanCurve` |
| Định dạng dự án | `.paxis`, UTI `com.photoaxis.document`, mã định dạng `photoaxis.document` | **`.viephoto`**, UTI `com.viephoto.document`, mã định dạng `viephoto.document`, MIME `application/x-viephoto-project` |

**Vì sao chọn đuôi `.viephoto`:** gắn trực tiếp với tên app, dễ nhận ra trong Finder, không trùng định dạng phổ biến nào. macOS hỗ trợ đuôi dài, nên không cần viết tắt khó hiểu như `.vph`.

**Tương thích (không làm hỏng dữ liệu cũ):**
- Tệp `.paxis` (mã `photoaxis.document`) vẫn mở và chỉnh được. Đó là kiểu nhập (`UTImportedTypeDeclarations`) do ViePhoto đảm nhận. ⌘S trên tệp `.paxis` vẫn ghi lại đúng tệp đó; "Lưu thành" đề xuất `.viephoto`.
- Hồ sơ `.paxcase` cũ vẫn được nhận diện như trước (chỉ báo, không mở).
- Bản khôi phục cũ đặt tên `.paxis` vẫn đọc được.
- **Chuyển dữ liệu một lần** (`LegacyMigration`, chạy trước khi app đọc cài đặt):
  - Chép các cài đặt từ vùng `local.photoaxis.development` mà vùng mới chưa có. Không chép khung cửa sổ và khóa hệ thống.
  - Chuyển thư mục `Application Support/local.photoaxis.development` (bản khôi phục) sang tên mới nếu tên mới chưa có.
  - Vùng cài đặt cũ được giữ nguyên.
  - Kiểm trên máy: ngôn ngữ `vi`, giao diện "Theo hệ thống" và thư mục `Recovery` đã sang ViePhoto.
- **Giữ nguyên:** liên kết GitHub và website (`nguyenduchai/PhotoAxis`), vì kho từ xa chưa đổi tên. Các báo cáo và receipt lịch sử vẫn ghi PhotoAxis đúng như thời điểm viết.
- **Đã cập nhật theo tên mới:** README, các tệp `HUONG_DAN_*.md`, `prompts/BOI_CANH_CHUNG.md` và ghi nhớ quy tắc build.

## Icon Liquid Glass

Icon vẽ hoàn toàn bằng code vector trong `scripts/generate-app-icon.swift`, không dùng ảnh, phông chữ hay tài nguyên bên ngoài, rồi đóng gói bằng `iconutil` thành `Resources/ViePhoto.icns` (10 cỡ, 16–1024 px). [Ảnh 1024 px](bang-chung/VIEPHOTO-20261119/icon-viephoto-1024.png).

- **Nền:** hình squircle bo góc liên tục (siêu elip) theo lưới icon macOS (thân 824/1024), chuyển màu xanh trời → xanh lam đậm, có vệt sáng góc trên trái, lớp bóng mặt kính và viền sáng mảnh.
- **Hai thẻ ảnh kính mờ** xếp lớp: thẻ sau nghiêng trái, thẻ trước nghiêng phải có viền sáng phía trên. Hai thẻ gợi ý lớp ảnh và ghép ảnh.
- **Trong thẻ trước:** hai đỉnh núi trắng, khe giữa hai đỉnh tạo thành chữ **V** (ViePhoto), và mặt trời vàng ấm.
- Đã sửa một lỗi khi vẽ: gradient nền ban đầu để lộ dải tối ở hai góc, nay được vẽ tràn toàn bộ.
- Icon hiện ở Dock, Finder, cửa sổ Giới thiệu, thẻ "Bắt đầu" của trang chủ và các hộp thoại của app.

## Phát hiện thêm khi cài: test ghi vào kho khôi phục thật

- **Hiện tượng:** lần mở đầu, ViePhoto tự mở một tài liệu trắng "Chưa đặt tên".
- **Nguyên nhân:** khi chạy test trong app, `DocumentCoordinator` không được chỉ định thư mục khôi phục nên ghi autosave vào kho khôi phục thật của người dùng. Lỗi này có từ trước khi đổi tên; hai bản khôi phục lúc 06:25 và 06:33 trùng giờ chạy test và benchmark.
- **Sửa:** khi chạy dưới XCTest, `RecoveryStore.defaultRoot` dùng thư mục tạm riêng cho mỗi tiến trình.
- Hai bản khôi phục thử đã xóa (bản trắng, revision 0, không phải dữ liệu người dùng).

## Kiểm tra

- Test mới:
  - Core `testNewIdentifierIsWrittenAndLegacyIdentifierStillOpens`.
  - App `LegacyMigrationTests`: chép cài đặt không ghi đè, bỏ khung cửa sổ, chuyển thư mục, chỉ chạy một lần, giữ vùng cũ.
- Test cũ cập nhật: tên tệp `.viephoto` trong Lưu thành và trong batch scan.
- Công cụ phát hành (Python): 18/18.

## Kết quả cuối

- **Kiểm tra (20/11/2026, build 30):**
  - `check.sh`: Core 27/27; App 264 ca = 253 PASS / 11 SKIP / 0 FAIL; 0 cảnh báo constraint.
  - `benchmark.sh`: 6/6 ca Release, không ca nào bị bỏ qua.
  - Quét bố cục: 0 lỗi.
- **Cài:**
  - **ViePhoto 1.0.0 (30)** tại `/Applications/ViePhoto.app`, thay build 28: sao lưu tạm → staging → thay.
  - Cây file khớp bản Release (`0d409bab…`); chữ ký strict hợp lệ.
  - Mở từ Applications: trang chủ hiện "ViePhoto 1.0.0 (30)", thoát bình thường.
- **Dọn bản cũ:**
  - Đã xóa:
    - backup tạm build 28;
    - `/Applications/PhotoAxis.app` (build 26);
    - các app Debug/Release trùng;
    - thư mục build cũ `~/Library/Developer/PhotoAxisBuilds` (khoảng 16 GB, người dùng đã đồng ý);
    - cache `local.photoaxis.development`.
  - Đã gỡ các mục LaunchServices cũ. Quét cuối chỉ còn `/Applications/ViePhoto.app`.
- [Receipt cài 30](bang-chung/BO-CUC-20261120/local-install-receipt-build30.json).
- Build 27 (trang chủ) và 28 (đổi tên) là các bản cài trung gian trong cùng đợt; build 30 gồm cả hai thay đổi đó cùng đợt rà bố cục ([báo cáo](BO_CUC_KICH_THUOC_2026-11-20.md)).
- Ad-hoc local, `releaseReady=false`, chưa push.
