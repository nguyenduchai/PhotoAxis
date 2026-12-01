# Phát hành ViePhoto

Bản phát hành là một tệp DMG gắn vào **GitHub Releases** của kho `nguyenduchai/ViePhoto`, kèm tệp checksum `.sha256`. Từ 02/12/2026 không còn GitHub Pages và GitHub Actions; README là trang giới thiệu, mọi kiểm tra chạy trên máy phát triển. Repo đổi tên từ `PhotoAxis` thành `ViePhoto` cùng ngày; GitHub tự chuyển hướng địa chỉ cũ.

## 1. Chuẩn bị

1. Tăng `CURRENT_PROJECT_VERSION` trong `Config/Base.xcconfig` khi nội dung app thay đổi (và `MARKETING_VERSION` khi đổi phiên bản).
2. Cập nhật `docs/RELEASE_NOTES.md`, `docs/KNOWN_ISSUES.md` và số build trong README.
3. Kiểm tra:

   ```bash
   ./scripts/check.sh
   ./scripts/benchmark.sh
   ```

## 2. Build và đóng gói

```bash
./scripts/build.sh Release
./scripts/make-dmg.sh
```

`make-dmg.sh` thực hiện các bước sau:

- Chép app vào một thư mục tạm, kèm lối tắt **Applications** để người dùng kéo thả.
- Tạo `ViePhoto-<phiên bản>-<build>.dmg` (UDZO, HFS+) trong `~/Library/Developer/ViePhotoBuilds/<mã>/dist/`. Không ghi đè DMG đã có.
- Kiểm `hdiutil verify`, mount chỉ đọc, kiểm chữ ký strict của app bên trong, số build và lối tắt Applications.
- Ghi `ViePhoto-<…>.dmg.sha256`.

## 3. Ký số

**Hiện tại (ad-hoc):** app chỉ có chữ ký ad-hoc từ `build.sh`. Người tải về phải xác nhận một lần khi mở lần đầu: Cài đặt hệ thống › Quyền riêng tư & Bảo mật › **Vẫn mở**, hoặc `xattr -dr com.apple.quarantine /Applications/ViePhoto.app`. README và ghi chú release phải ghi rõ điều này.

**Khi có chứng thư Developer ID** (cần tham gia Apple Developer Program; chỉ Account Holder tạo được chứng thư "Developer ID Application"):

1. Tạo chứng thư trong Xcode › Settings › Accounts › Manage Certificates. Kiểm tra bằng:

   ```bash
   security find-identity -v -p codesigning
   ```

   Chứng thư "Apple Development" **không** dùng được để phát hành.
2. Lưu hồ sơ notarize một lần. Người chủ tài khoản tự nhập Apple ID và mật khẩu ứng dụng:

   ```bash
   xcrun notarytool store-credentials viephoto
   ```

3. Đóng gói có ký và notarize:

   ```bash
   DEVELOPER_ID="Developer ID Application: Tên (TEAMID)" NOTARY_PROFILE=viephoto ./scripts/make-dmg.sh
   ```

   Script ký framework rồi đến app (hardened runtime, timestamp), ký DMG, gửi notarize và chờ kết quả, staple, rồi kiểm bằng `spctl`.

## 4. Đăng lên GitHub Releases

```bash
gh release create v1.0.0-build.32 \
  ~/Library/Developer/ViePhotoBuilds/<mã>/dist/ViePhoto-1.0.0-32.dmg \
  ~/Library/Developer/ViePhotoBuilds/<mã>/dist/ViePhoto-1.0.0-32.dmg.sha256 \
  --repo nguyenduchai/ViePhoto --title "ViePhoto 1.0.0 (build 32)" --notes-file <ghi-chú>.md --latest
```

- Bản ad-hoc vẫn phát hành là bản chính thức (Latest), giống VieZip. Ghi chú phát hành luôn kèm hướng dẫn mở lần đầu bằng tiếng Việt và tiếng Anh.
- Tag dạng `v<phiên bản>-build.<build>`.

## 5. Sau khi phát hành

- Tải DMG từ trang Release về máy (để có thuộc tính quarantine như người dùng thật), đối chiếu checksum, cài và mở thử.
- Trên máy phát triển chỉ giữ một app đã kiểm tại `/Applications/ViePhoto.app` (xem [Hướng dẫn build](HUONG_DAN_BUILD.md)).
