# Lưu đúng định dạng đang mở — build 22

Kiểm thử và cài local ngày11/10/2026; chốt bàn giao ngày12/10/2026.

**DONE triển khai, kiểm thử và cài vào Applications.** Theo yêu cầu mới, Lưu/⌘S ghi lại tệp đang mở ở định dạng PNG, JPEG, HEIC/HEIF hoặc `.paxis`; Lưu thành có bộ chọn định dạng native và đổi đích cho các lần lưu tiếp theo. Tài liệu mới mặc định `.paxis`; clipboard mặc định PNG. [Hướng dẫn sử dụng](../HUONG_DAN_LUU_DUNG_DINH_DANG.md).

Source: `1b2ddfb` triển khai, `06115b7` sửa tên cửa sổ sau Lưu thành. Release PhotoAxis **1.0.0 (22)**, arm64/minimum macOS14; UUID **D0EE2156-D9CC-3997-AFE1-CEB64A234822**, source fingerprint **2c87f05954da84b58642e541b01a50c1eba80850ef724b31937e955f72fc7188**. [Manifest](bang-chung/SAVE-FORMAT-20261011/build-manifest.json).

## Thay đổi đã thực hiện

- Tài liệu mở từ ảnh ghi nhận đường dẫn chuẩn hóa, định dạng thật qua ImageIO và revision tệp. Mở lại cùng tệp chọn tab hiện có; Place/chèn ảnh không đổi đích lưu. Ảnh nhập bình thường bắt đầu ở trạng thái đã lưu; ảnh đã được người dùng đồng ý thu nhỏ khi mở vẫn chưa lưu để ⌘S ghi được kết quả mới.
- Lưu ảnh tổng hợp ở kích thước canvas/PPI hiện hành; PNG giữ alpha, JPEG nền trắng, HEIC mã hóa bằng ImageIO. JPEG/HEIC lấy chất lượng nén từ cài đặt hiện có. Không thêm dependency, mô hình AI, engine hoặc schema dự án.
- Tệp không có chỉnh sửa được bỏ qua khi ⌘S, tránh mã hóa JPEG thêm lần. Lưu thành vẫn thực sự ghi bản sao. Đích lưu và dấu đã lưu chỉ cập nhật khi ghi thành công; Undo sau Lưu vẫn hoạt động. Lưu `.paxis` tiếp tục giữ lớp và nguồn nhúng nguyên byte.
- Mọi định dạng dùng tệp tạm và rename atomically; kiểm tra size/inode/mtime trước khi mã hóa và trước commit. Tệp chỉ đọc, thay đổi bên ngoài hoặc thuộc tab khác bị từ chối ghi đè. Revision không phải hash toàn bộ nội dung hoặc khóa liên tiến trình; không tuyên bố bảo vệ tuyệt đối mọi race từ ứng dụng khác.
- Hộp thoại Lưu thành dùng NSSavePanel với PhotoAxis/PNG/JPEG/HEIC–HEIF, tên/phần mở rộng/help tương ứng, nhãn VI–EN. Tên tab và tiêu đề cửa sổ chuyển theo đích mới. Thông báo đóng tài liệu giải thích lưu đúng định dạng và cách giữ lớp.

Lưu ảnh ghi đè tệp nguồn ngoài là **thay đổi người dùng đã duyệt**, thay quy tắc baseline chỉ lưu dự án và chỉ xuất PNG/JPEG. Nguồn nhúng trong tài liệu vẫn bất biến. Ảnh tổng hợp không chứa lớp editable khi mở lại; dùng Lưu thành `.paxis` để giữ lớp. Đầu ra vẫn theo pipeline sRGB8-bit/PPI/hướng chuẩn hóa, không giữ GPS/EXIF/HDR/codec gốc của HEIF. Không mở rộng sang PDF/PSD/TIFF/RAW editable.

## Kết quả kiểm thử

| Nhóm | Kết quả bản cuối | Bằng chứng/phạm vi |
| --- | --- | --- |
| Full Debug | **334 ca: 326 PASS / 0 FAIL / 8 SKIP** | Một run cuối source `06115b7`; không cộng rerun hoặc benchmark lịch sử |
| SaveFormat mới | **9 PASS** | Có ghi/đọc thật, nội dung ImageIO, alpha/PPI, đường dẫn và bảo toàn khi lỗi |
| ProjectDocument hồi quy | **6 PASS** | Persistence/import/coordinator/Undo liên quan |
| Release tooling | **18 PASS** | Unit tests cho công cụ phát hành hiện có |
| Release/project/plist/localization | **PASS** | 848 khóa VI–EN khớp, 617 references; strict ad-hoc signature; minOS14/arm64 |
| Native Release 22 tiếng Việt | **PASS theo phạm vi kiểm** | PNG/JPEG/HEIC directSave, Save As/Cancel/default format/tab–window name/project reopen |
| Cài Applications | **PASS local** | Bản22/version/executable/Core/cây file/strict signature khớp Release; native launch/Settings22 PASS; backup21 giữ riêng |
| Public stable | **CHƯA ĐẠT** | `releaseReady=false`, không DMG 22/push/remote CI/deploy trong chặng |

Chín ca mới bao phủ: (1) mở/lưu PNG/jpg/jpeg/JPG/heic/heif giữ định dạng thật/path/pixel/PPI/Undo–Redo; (2) JPEG sạch không nén lại và mở trùng không thêm tab; (3) Save As đổi đích cho lần ⌘S tiếp theo và `.paxis` giữ lớp; (4) chỉ đọc/định dạng lạ/tệp ngoài đổi giữ tài liệu chưa lưu; (5) sửa ngoài ngay trước commit/cancel giữ đích cũ, dọn staging; (6) không ghi đè tab khác/Place không đổi format; (7) clipboard/tài liệu mới và accessory VI–EN; (8) symlink lưu vào tệp thật, giữ symlink; (9) ảnh 8100 px được đồng ý thu nhỏ 8000 px vẫn dirty và ⌘S ghi đúng kích thước. [Inventory334](bang-chung/SAVE-FORMAT-20261011/test-case-inventory.json), [tổng hợp](bang-chung/SAVE-FORMAT-20261011/inventory-summary.json).

**8 SKIP được giữ nguyên lý do:** sáu benchmark Release opt-in không chạy trong chặng lưu ảnh; hai ca IME không kích hoạt được Telex hoặc không có nguồn Telex được bật trên host hiện tại. Không sửa test IME hoặc thiết lập bộ gõ để đổi kết quả. Synthetic Telex FAIL của build 21 vẫn là tồn đọng lịch sử chưa được chứng minh đã sửa; 0 FAIL hiện tại không chứng nhận Telex/VNI phần cứng. Positive Vision fixture NASA có provenance đã thực sự chạy PASS trong run hiện tại; không thay bằng injected mask.

Run cuối không có AutoLayout constraint warning. Log còn676 occurrences `MDB_MAP_FULL` và hai runtime QoS warnings ở ExportTests/MultiLayerPerspectiveTests. Các warning được ghi nhận, không tính thành ca FAIL và cũng chưa tuyên bố đã debug dứt điểm. Không lấy FPS/timing build 21 làm benchmark cho build 22. [Diagnostics](bang-chung/SAVE-FORMAT-20261011/diagnostics.json).

## Kiểm đầu ra native và cài đặt

Dùng bản QA riêng từ Release 22, thay bundle ID/resign local; executable UUID và Core SHA khớp Release. Dữ liệu là fixture lưới tổng hợp, tên tiếng Việt trong thư mục kiểm thử; không đụng ảnh cá nhân.

- Mở PNG 640×480/72PPI trạng thái đã lưu; chỉnh phơi sáng−1, Apply → chưa lưu; ⌘S → đã lưu, cùng đường dẫn, không hộp thoại đích. Header PNG thật, giữ alpha, SHA thay đổi so với fixture.
- Lưu thành mặc định PNG; Cancel giữ đích PNG. Chọn HEIC tự đổi extension/help; lưu bản sao và tiêu đề/tab chuyển đúng tên HEIC. Chỉnh−0,5 và ⌘S vẫn ghi HEIC 640×480/72PPI. Lưu thành lần sau mặc định HEIC.
- Lưu thành `.paxis`, đóng tab rồi mở lại: tên cửa sổ đúng, phơi sáng−0,5 vẫn hiện. Kiểm ZIP/document.json: một lớp ảnh editable, canvas/PPI đúng và source byte exact với fixture PNG ban đầu; không thay bằng PNG đã tổng hợp.
- JPEG EXIF 6 mở thành 480×640/72PPI; chỉnh−1 và ⌘S ghi JPEG thật, cùng `.jpeg`, orientation đã chuẩn hóa, trạng thái đã lưu. Lưu thành mặc định JPEG. Kiểm ImageIO qua `sips`, chữ ký PNG/JPEG/HEIC, ZIP và AX độc lập với test app. [Audit](bang-chung/SAVE-FORMAT-20261011/native-output-audit.json).

Khi kiểm bản đang chạy ở `/Applications/PhotoAxis.app`, ban đầu có **hai tài liệu cá nhân chưa lưu và một thao tác đang mở**. Đã hoãn cài, giữ nguyên phiên và yêu cầu chủ máy lưu/thoát bình thường. Sau đó process app không còn chạy trong hai lần kiểm độc lập; script kiểm lại trước staging và thay thế. Không tự quit, Save, Don't Save hoặc sửa documents/recovery/preferences. Không suy diễn cách process kết thúc hoặc kết quả lưu của tài liệu cá nhân. [Snapshot hoãn cài lịch sử](bang-chung/SAVE-FORMAT-20261011/local-install-pending.json).

**Bản22 đã được cài và mở từ Applications.** Version/build/UUID/executable SHA/Core SHA/cây file–mode–symlink/chữ ký strict khớp Release; bản21 được chuyển vào backup ngoài repo. Native Settings hiển thị1.0.0(22), giữ VI/Theo hệ thống/cm; đóng Settings để app ở màn hình chào trống. Bằng chứng cài/launch tại [receipt](bang-chung/SAVE-FORMAT-20261011/local-install-receipt.json), [AX Settings](bang-chung/SAVE-FORMAT-20261011/native-installed-settings.ax.txt) và [AX màn hình chào](bang-chung/SAVE-FORMAT-20261011/native-installed-welcome.ax.txt). Không có dấu “đang chờ cài” trong trạng thái hiện hành.

Bản Release 22 có7.042.336 byte regular-file payload, tăng 1,08% so với build 21 (6.967.360 byte); đây là kích thước bundle local, không phải RAM hoặc chứng nhận hiệu năng. Triển khai, kiểm chức năng Lưu và cập nhật local đã hoàn tất. Các gate public vẫn riêng biệt và chưa đóng.

[Bằng chứng/log/hashes](bang-chung/SAVE-FORMAT-20261011/README.md) · [Tiến độ](../TIEN_DO_TRIEN_KHAI.md) · [Tồn đọng](../KNOWN_ISSUES.md).
