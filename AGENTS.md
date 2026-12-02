# ViePhoto — quy ước làm việc

Kho GitHub: `https://github.com/nguyenduchai/ViePhoto` (trước 02/12/2026 tên là `PhotoAxis`; GitHub tự chuyển hướng địa chỉ cũ). Bản sao làm việc nằm trong `~/Developer`, ngoài iCloud Documents.

## Build và kiểm thử

- Dọn trước mỗi lần build: xóa DerivedData cũ của ViePhoto (`~/Library/Developer/ViePhotoBuilds/<mã>/DerivedData`, `~/Library/Developer/Xcode/DerivedData/ViePhoto-*`) hoặc trỏ `VIEPHOTO_BUILD_ROOT` tới một thư mục tạm mới.
- Dùng script trong `scripts/`; mọi bản build, kết quả test và DMG nằm trong `$VIEPHOTO_BUILD_ROOT` (mặc định `~/Library/Developer/ViePhotoBuilds/<mã>`), không bao giờ nằm trong repo hay thư mục đồng bộ iCloud.
  - `./scripts/check.sh`: kiểm project, chuỗi VI/EN, build Debug và chạy test Core + App.
  - `./scripts/build.sh Release`: build `ViePhoto.app` ký ad-hoc.
  - `./scripts/benchmark.sh`: đo hiệu năng trên bản Release.
- Project Xcode được sinh bởi `scripts/generate-project.py`. Khi thêm/xóa tệp Swift hay đổi target, sửa generator rồi chạy `python3 scripts/generate-project.py` và `--check`; không sửa `project.pbxproj` bằng tay.
- Cần Xcode 26 (SDK macOS 26). Không có GitHub Actions: build và kiểm thử chạy trên máy.
- Fixture chỉ là dữ liệu tự tạo bằng `scripts/generate-fixtures.swift`; không dùng ảnh hay tệp của người dùng.

## Chỉ giữ một bản chính thức

Quy ước người dùng chốt ngày 10/11/2026:

- Bản chạy chính thức duy nhất là `/Applications/ViePhoto.app`.
- Build và kiểm tra bản mới trước khi thay bản đang dùng. Không gỡ bản đang dùng khi bản thay thế chưa đạt kiểm tra; không đóng cưỡng bức app đang có tài liệu chưa lưu.
- Khi cài bản mới: chuyển bản cũ vào Thùng rác, không giữ bản sao lưu cài đặt. Sau đó dọn bản build tạm, app thử, DMG cũ và DerivedData của ViePhoto. Không tự làm trống Thùng rác.
- `/Applications/PhotoAxis.app` và dữ liệu biên dịch mang tên PhotoAxis là bản cũ của cùng ứng dụng. Vùng cài đặt `local.photoaxis.development` và `local.viephoto.development` là dữ liệu người dùng, giữ lại.
- Luôn giữ mã nguồn, Git, tài liệu, fixture và cài đặt người dùng.

## Phát hành DMG trên GitHub

Bản phát hành là DMG gắn vào **GitHub Releases** của `nguyenduchai/ViePhoto`, kèm tệp `.sha256`. Không dùng GitHub Pages.

1. Tăng `CURRENT_PROJECT_VERSION` (và `MARKETING_VERSION` khi đổi phiên bản) trong `Config/Base.xcconfig`; cập nhật `docs/RELEASE_NOTES.md`, `docs/KNOWN_ISSUES.md` và README.
2. Chạy `./scripts/check.sh` và `./scripts/benchmark.sh`.
3. `./scripts/build.sh Release` rồi `./scripts/make-dmg.sh`. Script tạo `ViePhoto-<phiên bản>-<build>.dmg` trong `$VIEPHOTO_BUILD_ROOT/dist/`, kiểm `hdiutil verify`, chữ ký, số build, lối tắt Applications và ghi `.sha256`.
4. Chỉ phát hành khi mã nguồn đã commit và đẩy lên `origin`:

   ```bash
   gh release create v<phiên bản>-build.<build> <dmg> <dmg>.sha256 \
     --repo nguyenduchai/ViePhoto --title "ViePhoto <phiên bản> (build <build>)" --notes-file <ghi-chú>.md --prerelease
   ```

   Bản ad-hoc luôn đánh dấu `--prerelease`. Ghi chú phát hành phải giữ hướng dẫn mở lần đầu (Quyền riêng tư & Bảo mật → **Vẫn mở**, hoặc `xattr -dr com.apple.quarantine /Applications/ViePhoto.app`).
5. Tải DMG từ trang Release về, đối chiếu checksum, cài và mở thử.

**Ký Developer ID và notarize** (khi có chứng thư "Developer ID Application" của Apple Developer Program; chứng thư "Apple Development" không dùng được):

```bash
security find-identity -v -p codesigning
xcrun notarytool store-credentials viephoto   # người chủ tài khoản tự nhập Apple ID và mật khẩu ứng dụng
DEVELOPER_ID="Developer ID Application: Tên (TEAMID)" NOTARY_PROFILE=viephoto ./scripts/make-dmg.sh
```

Script ký framework rồi app (hardened runtime, timestamp), ký DMG, notarize, staple và kiểm bằng `spctl`. Bản đã notarize có thể bỏ `--prerelease`.

## Git

- Không commit, push, mở hay merge PR khi người dùng chưa đồng ý.
- Tạo nhánh từ `main` cho mỗi thay đổi; chỉ xóa nhánh đã xác nhận merge.
- Không commit `xcuserdata`, bản build, DMG, chứng thư hay tệp `.env`.
