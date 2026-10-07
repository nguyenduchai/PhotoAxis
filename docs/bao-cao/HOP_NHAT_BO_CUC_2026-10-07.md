# Hợp nhất bố cục PhotoAxis — build 13, chốt 07/10/2026

**DONE triển khai và kiểm chứng local.** Yêu cầu mới của người dùng thay C08 hai bố cục bằng một workspace. Bỏ lựa chọn “Tập trung/Đầy đủ” khỏi app; giữ đủ chức năng thông qua **Thuộc tính · Lớp · Lịch sử** trong cùng một vùng bảng. P12/R02 vẫn BLOCKED_EXTERNAL, `releaseReady=false`.

## Thay đổi và cách dùng

Trước đây Tập trung mở từng bảng qua tab, còn Đầy đủ chia bảng thành nhiều vùng đồng thời. Hai cách trình bày khiến cùng một chức năng xuất hiện ở nhiều vị trí và chiếm thêm hàng chọn chế độ. Build 13 giữ một cách dùng thống nhất:

- **Thuộc tính:** màu và thông số của lớp đang chọn; thông tin tài liệu khi không chọn lớp.
- **Lớp:** chọn/sắp xếp/ẩn/khóa/độ mờ và thao tác lớp.
- **Lịch sử:** xem và chọn trạng thái chỉnh sửa; Undo/Redo vẫn dùng lệnh hiện có.
- Chỉnh sửa/OCR tiếng Việt/Bảng ảnh/Làm mờ–che giữ trong cùng sidebar. Nút thu gọn nằm ở header chung, luôn dùng được trong mọi trang và mọi tab. Mở lại bằng nút ở cạnh phải hoặc menu Xem; kéo đường chia để đổi độ rộng.

Header giảm từ 130 xuống 100 pt, thêm 30 pt cho nội dung. Khóa cũ `workspace.focused.v1` không còn được đọc; không reset chiều rộng/thu gọn, Tools, theme hoặc các tùy chọn khác. Tối/Sáng/Theo hệ thống giữ nguyên. Chuyển bảng không ghi History hoặc sửa model. Renderer, xử lý ảnh, nguồn nhúng, schema reader 1–5 không đổi.

Mã nguồn đã kiểm và đóng gói từ commit sạch **40e1fbc9a1de837f4b6e267f86b8d874fc135514** trên `codex/unified-workspace`. Commit sau đó chỉ bổ sung tài liệu/bằng chứng. Version 1.0.0 (13), arm64, minOS 14.0; Core và executable đã build lại. UUID Release **CBF0414E-F702-335B-86AC-DE33AFEA51CB**.

## Kiểm thử và bằng chứng

| Kiểm tra | Kết quả | Phạm vi |
| --- | --- | --- |
| Hosted AppKit liên quan | **24 PASS / 0 FAIL / 0 SKIP** | BasicToolsWorkspaceTests, WorkspaceTests, WorkspaceRefinementTests, MultiLayerPerspectiveTests: VI/EN, tab, reload, legacy preference, thu gọn, width 260/300/420 pt và hồi quy lệnh |
| Full Debug | **258 tổng: 251 PASS / 1 FAIL / 6 SKIP** | FAIL duy nhất: `ContentEditingTests.testInstalledVietnameseInputContext`, phím giả lập còn ASCII thay vì dấu Việt; exit 65 và xcresult giữ nguyên |
| Release tooling | **18 PASS** | Quy tắc artifact/checksum và public gate; không sửa để vượt gate |
| Release/project/localization | **PASS** | arm64, macOS14 minimum, ký ad-hoc strict; 675 khóa VI/EN và 544 tham chiếu |
| Native VI tối | **PASS theo phạm vi** | Mở dự án hai lớp/schema5; Levels 18/1,4/255; ba tab; không còn chọn chế độ; thu gọn/mở lại History; chuyển bốn trang rồi về đúng tab; nhân bản lớp→History→Undo trả Saved |
| Native EN sáng | **PASS theo phạm vi** | Mở cùng dự án, đủ Properties/Layers/History; tên lớp người dùng giữ tiếng Việt; thu gọn/mở lại giữ Layers |
| Dữ liệu dự án | **PASS** | ZIP CRC, nguyên byte project/model/asset so fixture gốc sau hai lượt; không cần lưu vì native Undo đã về Saved |
| DMG và bản sao Downloads | **PASS local** | Mount read-only/tree/codesign/GPL/source notice/detach/hash; app cây file/executable/Core khớp Release; source archive đúng commit GPL/build13 |

QA dùng bản sao Release với bundle ID và preferences riêng. UUID và Core SHA khớp Release; SHA executable QA khác do Info.plist/chữ ký, không nhận byte-identical. App đang cài trong Applications không bị thay tự động. Ảnh chụp dùng fixture tự tạo; không dùng tài liệu cá nhân. Evidence folder mang ngày phiên bắt đầu 06/10, báo cáo chốt theo ngày client 07/10; timestamp gốc của công cụ giữ nguyên.

Lệnh chính đã chạy:

```sh
xcodebuild -project PhotoAxis.xcodeproj -scheme PhotoAxis -configuration Debug \
  -destination 'platform=macOS,arch=arm64' \
  -derivedDataPath "$BUILD_ROOT/DerivedData" \
  -resultBundlePath "$BUILD_ROOT/test-results/UnifiedWorkspace-targeted-20261006.xcresult" \
  -only-testing:PhotoAxisAppTests/BasicToolsWorkspaceTests \
  -only-testing:PhotoAxisAppTests/WorkspaceTests \
  -only-testing:PhotoAxisAppTests/WorkspaceRefinementTests \
  -only-testing:PhotoAxisAppTests/MultiLayerPerspectiveTests \
  CODE_SIGN_IDENTITY=- DEVELOPMENT_TEAM= test
scripts/check.sh
scripts/build.sh Release
python3 -m unittest discover -s Tests/ReleaseTooling -v
python3 scripts/generate-project.py --check
python3 scripts/check-localization.py
python3 scripts/distribution.py local
```

`DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer`; BUILD_ROOT ở Library/Developer, ngoài Documents. Máy M1 Pro/32 GiB/macOS27.0.1/Xcode27/Retina2×. [Manifest](bang-chung/UNIFIED-WORKSPACE-20261006/build-manifest.json), [kết quả full](bang-chung/UNIFIED-WORKSPACE-20261006/test-summary.json), [targeted](bang-chung/UNIFIED-WORKSPACE-20261006/targeted-summary.json), [native QA](bang-chung/UNIFIED-WORKSPACE-20261006/native-qa.json), [audit](bang-chung/UNIFIED-WORKSPACE-20261006/native-project-audit.json).

![Thuộc tính tiếng Việt, một workspace](bang-chung/UNIFIED-WORKSPACE-20261006/native-vi-properties.png)

![Lớp tiếng Anh, cùng bố cục](bang-chung/UNIFIED-WORKSPACE-20261006/native-en-layers.png)

## Đầu ra đã giao

- `$HOME/Downloads/PhotoAxis-1.0.0-build13-arm64-local.dmg` — 2,840,506 bytes, SHA-256 `f896c8a1d3feeadce8896c4ff9fb057ffe34ab2872aa4f6ab4aeb62457507042`.
- `$HOME/Downloads/PhotoAxis-1.0.0-build13-source.tar.gz` — GPLv3 corresponding source tại đúng commit; SHA-256 `80552865ba27c8dd1b57246823755e85e020acad270d81b45efd26208d330f65`.
- App, DMG, source, receipt và hướng dẫn: `$BUILD_ROOT/Deliverables/2026-10-06-build13-unified-workspace`.
- [Receipt](bang-chung/UNIFIED-WORKSPACE-20261006/delivery-receipt.json), [manifest đóng gói](bang-chung/UNIFIED-WORKSPACE-20261006/distribution-manifest.json), [log](bang-chung/UNIFIED-WORKSPACE-20261006/packaging.log).

## Giới hạn và việc còn mở

Full suite còn Telex FAIL và hai QoS warnings; log Metal `MDB_MAP_FULL` được giữ. Không phát sinh lỗi hợp nhất trong 24 ca và native scope đã kiểm, không suy ra toàn app hết bug. Sáu benchmark opt-in không chạy lại trong chặng UI này; các số đo build12 ở P12 runtime là lịch sử, không chứng nhận FPS build13. Renderer không đổi không thay thế phép đo native physical-input/continuous hoặc máy chuẩn.

19/43 trong ma trận vẫn là nghiệm thu build3 lịch sử. A01/A02/A39 chỉ có bằng chứng bổ sung theo phạm vi, không tick toàn ca. M1/16GB/macOS14/non-Retina, full VI/EN/IME, dữ liệu Scan thực, full Paint/Privacy/100 ảnh/OCR cold-warm, memory dài hạn, Developer ID/notary/Gatekeeper/cài sạch vẫn chưa đóng. App/DMG này ký ad-hoc local; chưa push/CI remote/deploy website build13. [Cài đặt](../HUONG_DAN_CAI_DAT.md), [hướng dẫn công cụ](../HUONG_DAN_CONG_CU_CO_BAN.md), [tiến độ](../TIEN_DO_TRIEN_KHAI.md) đã cập nhật. Phần public độc lập vẫn theo P12–P15 và các gate đã ghi.
