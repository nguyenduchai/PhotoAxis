# Tối ưu mở tệp — PhotoAxis 1.0.0 (23)

Kiểm thử/đo/cài ngày12/10/2026; đối chiếu độc lập và chốt bàn giao ngày14/10/2026.

**DONE triển khai, đo trước/sau, kiểm hồi quy và cài bản23 vào Applications.** Source triển khai `7d97bdd`, sửa kiểm soát cache `e958c03`. Không thêm tùy chọn hoặc chức năng mới; luồng Mở/Đặt ảnh hiện có được giảm xử lý lặp. Giữ cơ chế Lưu đúng định dạng đã được duyệt ở build 22.

## Thay đổi và phạm vi

- `.paxis`: ZIP reader trả lại schema đã giải mã trong bước kiểm archive, ProjectStore dùng kết quả này thay vì giải mã `document.json` lần thứ hai. Vẫn kiểm đầy đủ cấu trúc ZIP, kích thước, giải nén/CRC của mọi entry, schema/quota, source SHA/metadata và preview trước khi mở tài liệu. Schema dự án và định dạng archive không đổi; API `BoundedZIP.read` cũ vẫn đi qua cùng kiểm tra.
- Ảnh PNG/JPEG/HEIC/HEIF: ảnh nguồn không thay đổi chỉ tính SHA một lần. Nếu **cùng toàn bộ nội dung byte** đã được giải mã và còn trong cache giới hạn256 MiB, tái sử dụng bitmap sRGB chuẩn hóa thay vì decode/normalize lại. Mỗi lần vẫn đọc bản sao byte sở hữu riêng, kiểm type/metadata/hướng ảnh/quota/cancellation và tính SHA. Cache không được dùng để chấp nhận tệp mới chỉ vì trùng tên/đường dẫn. Chỉ bitmap có dấu xác minh mới được dùng cho import hoặc asset dự án đã xác minh; entry không có dấu phải decode lại.
- Giao diện: tài liệu ảnh được đánh dấu đã lưu trước khi thêm vào workspace; bỏ notification thừa sau Place/add. Mở một JPEG có ba lần cập nhật thay vì năm, giảm 40% số lần cập nhật. Không coi tỷ lệ này là 40% tăng tốc giao diện. Ảnh đã được đồng ý thu nhỏ vẫn dirty, luồng Undo/Save/SaveAs không đổi.

Cache vẫn trong giới hạn cũ, không giữ thêm bản decode bên ngoài cache, không map tệp có thể bị sửa ngoài vào asset nhúng, không bỏ kiểm tệp để đổi lấy tốc độ. Không thêm dependency/engine/schema/AI. Bundle regular files tăng từ 7.042.336 lên 7.044.944 byte, khoảng 0,04%; đây là dung lượng payload, không phải số đo RAM.

## Đo trước/sau

Cùng harness Release, cùng hash fixture, năm lượt đo mỗi đường sau warm-up filesystem/GPU trên host M1 Pro/32 GiB/macOS 27.0.1. Source ứng dụng trước là build 22/`37bbe5a`, thêm cùng harness đo; sau là build 23/`e958c03`. Không tính tạo fixture vào thời gian mở.

| Đường đo | Median trước | Median sau | Giảm thời gian |
| --- | ---: | ---: | ---: |
| JPEG 24 MP: đọc/prepare → bitmap viewport hoàn tất | 100,39 ms | 96,69 ms | 3,7% |
| PNG 24 MP nhiều chi tiết: đọc/prepare → bitmap viewport hoàn tất | 810,40 ms | 756,02 ms | 6,7% |
| Nhập lại cùng JPEG 24 MP còn trong cache | 75,41 ms | 4,35 ms | 94,2% |
| Nhập lại cùng PNG 24 MP còn trong cache | 786,05 ms | 51,15 ms | 93,5% |
| `.paxis`, bốn lớp cọ/131.072 điểm: reader kiểm xong | 751,20 ms | 366,51 ms | 51,2% |
| Coordinator JPEG 24 MP: tab sẵn sàng, chưa gồm desktop presentation | 73,97 ms | 75,24 ms | -1,7% |

Bước prepare riêng của JPEG tăng từ 74,19 lên 75,18 ms (+1,3%, chưa có cải thiện rõ trong run này); PNG giảm 6,1%. JPEG synthetic có 2.102.290 byte; PNG noise có 83.383.107 byte; dự án paint 3.941.846 byte. PNG này có entropy cao, không đại diện mọi scan/screenshot. Mức tăng tốc cache chỉ áp dụng khi cùng nội dung còn trong cache; đóng tài liệu/clear cache/eviction/mở ảnh khác phải decode bình thường. Không chuyển số cache thành tốc độ mở lần đầu.

**Thời gian tab-ready JPEG gần như không đổi trong phép đo.** Chỉ khẳng định đã giảm lần cập nhật và cải thiện các bước worker/reader nêu trên. Chưa đo từ chọn tệp đến frame được trình bày trên desktop, khởi động lạnh, SSD/network/iCloud chưa tải, macOS 14 hoặc máy chuẩn M1/16GB. Không tuyên bố toàn bộ thao tác Mở nhanh hơn50% hay native 60 FPS.

Một lượt chuẩn bị fixture ban đầu bị từ chối vì vượt 32.768 điểm trên một lớp; đã sửa fixture thành bốn lớp hợp lệ, giữ nguyên giới hạn. Lượt đó không phải số đo trước hợp lệ và không được cộng vào kết quả ứng dụng. [Provenance](bang-chung/OPEN-FILE-20261012/measurement-provenance.json), [before](bang-chung/OPEN-FILE-20261012/before22-results.json), [after](bang-chung/OPEN-FILE-20261012/after23-results.json), [comparison](bang-chung/OPEN-FILE-20261012/comparison.json).

## Kiểm thử và kiểm native

- Full Debug: **341 ca, 332 PASS/0 FAIL/9 SKIP**. Hai ca Release chạy thực sự PASS: benchmark mở tệp mới và benchmark mở/xuất PNG 24 MP hiện có. Join theo target+identifier thành **334 PASS/0 FAIL/7 SKIP**, không cộng baseline, targeted hoặc rerun.
- Sáu ca hồi quy mới PASS: cache giữ EXIF/P3/alpha/source bytes; quota/cancellation/eviction vẫn chặn đúng; tệp đổi/truncated không dùng pixel cũ; workspace lần đầu thấy tài liệu ảnh đã saved với lần cập nhật giới hạn; ZIP trả schema đã kiểm và vẫn từ chối CRC lỗi ở entry phía sau; cache của renderer chưa xác minh không được cung cấp bitmap cho nguồn ảnh hoặc asset dự án đã xác minh.
- Nhóm liên quan 28 ca trên bản đầu PASS; bản cuối chạy đầy đủ 341 ca, gồm toàn bộ sáu regression mới; toàn bộ SaveFormat và persistence hiện có trong full Debug PASS. 18 release-tooling PASS; project/plist/localization 848 khóa VI–EN/617 references PASS. Một fixture NASA có provenance thực sự chạy positive Vision PASS trong full Debug, không thay bằng injected mask.
- Bảy SKIP cuối gồm năm benchmark khác không chạy chặng này và hai Telex do host/context không có nguồn Telex khả dụng. Không sửa IME/test/thiết lập bộ gõ; FAIL synthetic Telex build 21 vẫn chưa được chứng minh đã sửa. Public/hardware qualification giữ riêng.
- Native bản QA riêng từ Release 23, UUID/Core khớp: mở JPEG 6000×4000/72PPI, mở cùng bytes ở đường dẫn khác thành tab mới, mở `.paxis`512×512/144PPI có đủ bốn lớp cọ, mở PNG 640×480 có alpha. Tất cả về Saved; xem ảnh chụp xác nhận canvas/layers thực, không chỉ AX. Chỉnh phơi sáng PNG rồi ⌘S giữ đúng PNG/alpha và Dirty→Saved. Dữ liệu đều synthetic ngoài phiên cá nhân.
- Một lỗi đường truyền Sky trong lượt QA đầu được nối lại: process QA còn sống, tiếp tục đúng modal đã quan sát, PNG mở/lưu thành công. Không ghi lỗi bridge thành crash ứng dụng. Toàn bộ các ca native trên được lặp trên binary cuối `e958c03`, UUID/Core khớp Release; lượt cuối không gặp lỗi bridge.

Log/ảnh/AX/CRC/header/source hash và inventory trong [bằng chứng](bang-chung/OPEN-FILE-20261012/README.md). Full Debug cuối có0 constraint warning, 692 `MDB_MAP_FULL` occurrences và 2 runtime QoS warning. Các diagnostic còn được ghi trong [diagnostics](bang-chung/OPEN-FILE-20261012/diagnostics.json); không đồng nhất0 FAIL với đã xử lý mọi warning hoặc chứng nhận hiệu năng dài hạn.

Ca cache provenance mới đã **FAIL trước sửa (hai assertions)** trên `7d97bdd`, tái hiện bằng bitmap renderer chưa xác minh mang descriptor của một nguồn khác. Đã thêm dấu xác minh theo entry, dọn dấu cùng cache/eviction và kiểm dấu trước reuse của import/asset dự án; ca này PASS trong full Debug cuối. [Log trước sửa](bang-chung/OPEN-FILE-20261012/cache-provenance-before.log), [summary trước sửa](bang-chung/OPEN-FILE-20261012/cache-provenance-before-summary.json). Đây là lỗi đã phát hiện và sửa trong chặng, không bỏ test để làm xanh.

## Cài đặt và bàn giao

Release 23 UUID **7CFB4D22-14C7-31CD-9814-4DDA8BCBB0BC**, arm64/minOS14, fingerprint nguồn **1f39b48e165bd43222fe12c8f58f2058e61354b72f917aea2dec25dd50b7b51e**. Version/executable/Core/cây file/mode/symlink/strict ad-hoc signature bản cài khớp Release. [Manifest](bang-chung/OPEN-FILE-20261012/build-manifest.json), [receipt](bang-chung/OPEN-FILE-20261012/local-install-receipt.json).

Main app không chạy trong preflight và trước thay; QA fixture đã quit bình thường. Giữ backup22 tại `$BUILD_ROOT/InstalledBackups/2026-10-12-203812-build22-before-open23/PhotoAxis.app`; bản23 đầu `7d97bdd` cũng được giữ tại `$BUILD_ROOT/InstalledBackups/2026-10-12-210136-build23-interim-before-open23-final/PhotoAxis.app` trước cập nhật cuối. Lần cập nhật cuối đã kiểm workspace main trống rồi Cmd+Q bình thường, kiểm lại process vắng trước thay. Không force quit/Save/Don't Save hoặc sửa tài liệu/recovery/preferences người dùng. Bản mới đã mở từ Applications, Settings hiển thị 1.0.0 (23), giữ VI/Theo hệ thống/cm; app để ở màn hình chào trống.

`releaseReady=false`: chưa đóng full native/cold-open/máy đích/IME phần cứng/VoiceOver/resize/máy in/dataset/quota/tải dài hạn/Developer ID/notarization/cài sạch.19/43 acceptance là build 3 lịch sử. Không push/remote CI/website/DMG23 trong chặng này. [Tiến độ](../TIEN_DO_TRIEN_KHAI.md), [tồn đọng](../KNOWN_ISSUES.md).

Đối chiếu ngày14/10/2026: bản cài trong Applications, Release, fingerprint nguồn và hai backup vẫn khớp receipt. Đây là xác minh chỉ đọc; giữ nguyên bằng chứng native/kiểm thử ngày12/10, không suy diễn trạng thái phiên người dùng hiện tại.
