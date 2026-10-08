# Triển khai Cài đặt và nền mở đầu — 08/10/2026

**DONE triển khai, kiểm tra và cài local PhotoAxis 1.0.0 (19).** Người dùng chốt phương án Cài đặt và yêu cầu nền mở đầu phù hợp chế độ tối. Source sản phẩm `0323f00`, nhánh `codex/full-app-qa`. Bản Release trong `/Applications/PhotoAxis.app` đã mở lại thành công; bản build 18 được giữ ngoài repo để phục hồi. Không push/deploy/public trong chặng này.

## Thay đổi đã thực hiện

- Cửa sổ AppKit 960×680 pt, tối thiểu 800×560 pt, sidebar 190 pt; bảy nhóm Giao diện / Không gian / Công cụ / Tệp & Phục hồi / Xuất & In / Hiệu năng / Phím tắt. Nội dung cuộn; sidebar/footer cố định. Nhãn và mô tả trái, điều khiển phải, đường phân cách nhẹ, trạng thái/phạm vi áp dụng rõ.
- Tìm kiếm tiếng Việt/Anh, không phân biệt dấu/chữ hoa. Các lựa chọn hợp lệ tự lưu; reset theo nhóm. Giữ các khóa UserDefaults cũ; những tùy chọn mới có giá trị mặc định và fallback khi dữ liệu hỏng. Không đổi schema `.paxis`, quota hay lịch sử.
- Theme Sáng/Tối/Theo hệ thống, công tắc gợi ý công cụ, zoom ban đầu Vừa cửa sổ/100%, giấy/chiều/lề/gap mặc định In. Zoom chỉ dùng cho tab tiếp theo; In/Export chỉ dùng cho hộp thoại tiếp theo. Giữ heuristic kích thước thực cho ảnh thẻ. Không lưu máy in, không gửi job giấy.
- Phím tắt đọc từ menu thực tế; Xuất vẫn ⌥⇧⌘S. Lọc các tác vụ Fn/Globe được macOS chèn để tránh hiển thị sai thành phím chữ D/E/F.
- Ưu tiên độ mượt giảm sampling preview tương tác; sau 150 ms ngừng thao tác vẫn render đầy đủ. Xuất/In không dùng độ phân giải tương tác.
- Nền mở đầu vẽ native bằng gradient than xanh, lưới nhẹ và đường nét khung ảnh; có biến thể sáng. Không có file ảnh tải/giải mã, timer hoặc mạng. Chỉ hiện khi không có tài liệu, không phủ ảnh đang mở hoặc thay pixel xuất.
- Kiểm tra native phát hiện mô tả header bị co quá hẹp; đã sửa giãn hàng, căn cột/nút footer và vị trí/màu icon theme, rồi chạy lại hồi quy liên quan.

## Kiểm thử và bằng chứng

| Phạm vi | Kết quả | Giới hạn |
|---|---|---|
| Full Debug XCTest | 270 ca: 262 PASS / 1 FAIL / 7 SKIP | FAIL Telex đã biết; 6 benchmark opt-in và 1 portrait Vision không cung cấp fixture |
| Swift Testing Core | 33 PASS | API kiểm thử khác; đã tính vào inventory tổng |
| Inventory tổng duy nhất | **303 ca: 295 PASS / 1 FAIL / 7 SKIP** | Không cộng trùng lượt chạy lại |
| 7 ca Cài đặt mới + 1 ca preview mới | 8 PASS | Persistence/fallback, tìm kiếm, reset/validation, In, zoom, tooltip, artwork, sampling/pixel |
| Sau sửa giao diện cuối | **29/29 PASS** | SettingsRedesign/PreferencesAppearance/Workspace/WorkspaceRefinement; toàn bộ bộ kiểm thử trước đó không chạy lại sau các chỉnh sửa vẽ và lọc phím tắt |
| Release | BUILD SUCCEEDED | arm64, macOS ≥14, ký ad-hoc |
| Release tooling | 18/18 PASS | Kiểm tra policy/đóng gói; không phải ký Developer ID/notary |
| Project/localization/plist/diff | PASS | 803 khóa VI/EN, 598 tham chiếu, project đúng inventory |
| Native Release VI | PASS theo thao tác đã thực hiện | Bảy nhóm, tìm kiếm không dấu, theme sáng/tối, lề sai 99 bị từ chối, lề 18/giấy ngang đi vào ⌘P; artwork ẩn khi mở fixture |
| Native Release EN | PASS theo thao tác đã thực hiện | Interface sáng, nhãn/layout, tìm kiếm recovery |
| Cài Applications | PASS | Version/build/UUID/executable/Core/cây file gồm mode và symlink/strict signature khớp Release; app mở lại, Settings hiện (19), giữ theme Theo hệ thống và đơn vị cm của người dùng |

Full Debug vẫn trả exit 65 vì `ContentEditingTests.testInstalledVietnameseInputContext`: synthetic NSEvent nhận `tieengs vieetj` thay vì `tiếng việt`. Không đổi ca này sang PASS hoặc bỏ khỏi bộ test. Metal `MDB_MAP_FULL`, cảnh báo QoS và dịch vụ macOS vẫn xuất hiện; hardware Telex/VNI, VoiceOver thực, macOS14/non-Retina/máy chuẩn và máy in giấy chưa được chứng nhận trong chặng này.

Phép đo preview trên fixture tổng hợp 240×160 px, các lớp ảnh/văn bản/paint, viewport 1200×800 pt ở 2×: warm-up hai lượt, 10 mẫu đo/profile, chạy xen kẽ. Tự động dùng 960.000 pixel, Ưu tiên độ mượt dùng 540.000 pixel, giảm **43,75%**. Median full-run tương ứng **1,611 / 1,490 ms**; thời gian thay đổi giữa các lượt chạy. Bitmap khi dừng ở 2400×1600 pixel **khớp hoàn toàn**. Đây là đo worker trên fixture nhỏ cùng máy; không nhận chứng nhận tăng FPS native/24 MP hay giảm RAM.

## Bản cài và phạm vi còn lại

- Installed UUID `C14CC4A2-42B8-31BC-982A-68B2BD6AF47E`; source `0323f00`.
- Backup: `$BUILD_ROOT/InstalledBackups/2026-10-08-224841-build18-before19/PhotoAxis.app`, với `$BUILD_ROOT=/Users/admin/Library/Developer/PhotoAxisBuilds/83990cd22abb`.
- Trước cập nhật, app chính không có tài liệu mở; dùng Quit bình thường và kiểm tra process đã dừng. QA VI/EN dùng app copy với bundle ID riêng, UserDefaults/recovery riêng và ảnh lưới tổng hợp. Không bỏ tài liệu người dùng.
- Gate public giữ **`releaseReady=false`**; chưa tạo DMG/source package build 19, chưa push/CI remote/website trong chặng này. DMG build 18 là bản giao lịch sử, không chứa thay đổi mới.
- Mẫu Bảng ảnh đặt tên và nhập/xuất cài đặt vẫn là đề xuất sau này, ngoài gói đã chốt trước mắt.

[Bằng chứng](bang-chung/SETTINGS-20261008/README.md), [receipt cài](bang-chung/SETTINGS-20261008/local-install-receipt.json), [hướng dẫn Cài đặt](../HUONG_DAN_CAI_DAT.md), [tiến độ](../TIEN_DO_TRIEN_KHAI.md).
