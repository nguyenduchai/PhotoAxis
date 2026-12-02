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

## Tự động đẩy lên GitHub và chốt build

Người dùng chốt ngày 02/12/2026, thay cho quy tắc cũ “không commit/push khi chưa được đồng ý”:

- **Mỗi chỉnh sửa hoàn chỉnh đều được commit và đẩy lên GitHub ngay**, không cần hỏi lại:

  ```bash
  python3 scripts/push-github.py -m "Tiêu đề" [-m "Thân"]
  ```

  Script commit mọi thay đổi, đẩy nhánh hiện tại và đưa `main` tới cùng commit (chỉ fast-forward, không force-push). Script dừng lại nếu origin có commit mới chưa kéo về, nếu có tệp trông như bí mật hoặc tệp lớn hơn 50 MB.
- Chỉ đẩy khi thay đổi đã xong và qua kiểm tra phù hợp (`./scripts/check.sh` khi sửa mã); không đẩy trạng thái dở dang hoặc build hỏng. Thay đổi chỉ là tài liệu/README không cần chốt build.
- **Chốt build** (khi người dùng nói chốt build, hoặc thay đổi mã đã xong và cần thành bản chính thức):
  1. Tăng `CURRENT_PROJECT_VERSION` (và `MARKETING_VERSION` khi đổi phiên bản) trong `Config/Base.xcconfig`; viết mục đầu `docs/RELEASE_NOTES.md` dạng `# ViePhoto <phiên bản> (<build>): …`; cập nhật huy hiệu phiên bản và Lịch sử phiên bản trong README, `docs/KNOWN_ISSUES.md` nếu cần.
  2. Chạy `./scripts/check.sh` (và `./scripts/benchmark.sh` khi đụng tới hiệu năng), rồi đẩy bằng `push-github.py`.
  3. Chạy `python3 scripts/finalize-build.py`. Script làm trọn chuỗi:
     - Cổng kiểm tra: ghi chú phát hành đúng build, tag chưa dùng cho commit khác, Git sạch và đã đẩy, project và chuỗi VI/EN.
     - Build Release sạch trong thư mục tạm.
     - Thay `/Applications/ViePhoto.app`: bản cũ (và `/Applications/PhotoAxis.app` nếu còn) vào Thùng rác kèm `restore-map.json`, không giữ bản sao lưu.
     - Đóng DMG từ đúng bản đã cài, tag `v<phiên bản>-build.<build>`, tạo GitHub Release đánh dấu **Latest** kèm DMG và `.sha256`.
     - Dọn bản build tạm, DMG tạm và DerivedData của ViePhoto/PhotoAxis.
- `python3 scripts/finalize-build.py --dry-run` chỉ build, ký, đóng DMG và kiểm tra trong thư mục tạm rồi tự xóa; không cài, không đẩy.
- Script chạy lại được nếu một bước sau lỗi: bước cài được bỏ qua khi bản cài đã đúng build.
- Nếu ViePhoto đang mở, script dừng lại và nhờ người dùng lưu và thoát app; không đóng cưỡng bức.
- Bản phát hành ký ad-hoc, chưa notarize. Ghi chú phát hành do script sinh luôn giữ hướng dẫn mở lần đầu (Quyền riêng tư & Bảo mật → **Vẫn mở**, hoặc `xattr -dr com.apple.quarantine /Applications/ViePhoto.app`). Các Release cũ trên GitHub được giữ làm lịch sử.

**Ký Developer ID và notarize** (khi có chứng thư "Developer ID Application" của Apple Developer Program; chứng thư "Apple Development" không dùng được):

```bash
security find-identity -v -p codesigning
xcrun notarytool store-credentials viephoto   # người chủ tài khoản tự nhập Apple ID và mật khẩu ứng dụng
DEVELOPER_ID="Developer ID Application: Tên (TEAMID)" NOTARY_PROFILE=viephoto ./scripts/make-dmg.sh
```

`make-dmg.sh` ký framework rồi app (hardened runtime, timestamp), ký DMG, notarize, staple và kiểm bằng `spctl`.

## Git

- Commit và đẩy theo mục trên; không bao giờ force-push. Mở PR hay merge PR chỉ khi người dùng yêu cầu.
- Chỉ xóa nhánh đã xác nhận merge.
- Không commit `xcuserdata`, bản build, DMG, chứng thư hay tệp `.env`.
