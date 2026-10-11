# Công cụ thiết yếu và kiểm thử PhotoAxis — 10–11/10/2026

**DONE local: T01–T03 đã triển khai, kiểm thử/debug và tự cài PhotoAxis 1.0.0 (20) vào `/Applications/PhotoAxis.app`.** Source triển khai `3bd8ecf`, sửa bố cục cuối `56c1997`; nhánh `codex/full-app-qa`. `releaseReady=false`: chặng phát triển local hoàn tất, nghiệm thu public chưa đóng.

## Chức năng đã triển khai và cách mở

| ID | Đầu ra thực tế | Vị trí/giới hạn |
|---|---|---|
| E01 | Vùng chọn đa giác; thay/cộng/trừ/đảo, mềm mép 0–50 px; Enter đóng/Esc hủy/Cmd+D bỏ chọn | Nhóm Vùng chọn, phím L. Tối đa 32 vùng, 256 điểm/đa giác và 1024 điểm tổng. Chưa freehand/Magnetic Lasso/Magic Wand. Controls hiện inline hoặc qua `…` khi thiếu chỗ. |
| E02 | Một mặt nạ mỗi lớp ảnh, thumbnail, bật/tắt/đảo/xóa; cọ đen ẩn, cọ trắng hoặc Tẩy hiện, Undo | Thuộc tính → Mặt nạ lớp ảnh; click thumbnail trong Lớp để chuyển Brush sang mask. Nguồn giữ nguyên, strokes ở tọa độ nguồn trước homography. Clone Stamp rời chế độ mask; không paint lớp khóa/ẩn/mask bị tắt. |
| E03 | Curves RGB tổng hợp 5 điểm neo đầu vào cố định; kéo đầu ra, reset, preset tương phản nhẹ/sáng trung gian | Thuộc tính lớp ảnh; không Curves từng kênh/adjustment-layer riêng. |
| E04 | Nhiệt độ/tint −100…100, lấy mẫu trung tính 5×5 | Tham số tương đối, không Kelvin. Reject vùng quá tối/cháy hoặc alpha không hợp lệ. |
| E05 | Unsharp mức 0–200%, bán kính 0,1–10 px, ngưỡng 0–100; so sánh Trước | Dùng chung engine Scan và lớp ảnh thường, giữ alpha. Không AI/phục hồi chi tiết đã mất. |
| Q01 | Mẫu Bảng ảnh mặc định/lưu/chọn/đổi tên/xóa trên máy | Bảng ảnh hiện có; chỉ lưu số ảnh/trang 1/2/4/6, hướng giấy và hiện tên tệp. Không lưu ảnh, đường dẫn, tiêu đề/chú thích/ghi chú. Giữ bản nháp khi chọn mẫu; tối đa 20 mẫu, tên 64 ký tự, payload 32 KiB. |

Không thêm menu Điều tra hoặc workspace thứ hai, thư viện mới/mô hình tải thêm/cloud. OCR, Scan, Brush/Clone, che thông tin, ảnh thẻ và In tiếp tục luồng hiện có. [Hướng dẫn thao tác](../HUONG_DAN_CONG_CU_THIET_YEU.md) ghi rõ giới hạn và ví dụ.

So sánh Trước/Sau giữ cùng zoom/pan/hình học; Save/Export/Print dùng trạng thái After đã chốt. `.paxis` dùng schema 6 khi cần payload mới, reader 1–6; kiểm legacy/defaults/round-trip/downgrade/newer-version rejection. Source nhúng không bị thay byte. Mặt nạ chỉ ẩn phần ảnh trong composite, không xóa nguồn khỏi dự án; đầu ra chia sẻ bảo mật là PNG/JPEG/PDF đã rà soát.

Sửa mép ảnh thẻ dùng lớp nguồn được giữ lại và mask/cọ. Pixel alpha 0 của raster đã tách nền không thể tự khôi phục bằng cọ trắng trên chính raster đó; guide hướng dẫn hiện lớp nguồn giữ lại, mask đen và cọ trắng để khôi phục vùng tóc/vai từ pixel thật. Đây là chỉnh thủ công, không AI refinement.

## Lỗi đã debug và xử lý hiệu suất

1. Lấy mẫu cân bằng trắng trước đây suy gain trực tiếp từ sRGB: chuyển sang linear RGB trước phép tính; kiểm mẫu màu/alpha/tối/cháy độc lập.
2. Mask trắng ở tỷ lệ preview lẻ tạo viền tối/trong suốt: clamp rồi scale/crop extent hữu hạn; oracle alpha và cache/không cache khớp byte.
3. Phiên In bị thừa kế hướng giấy trước: tạo `NSPrintInfo` riêng cho từng job. Chỉ dung sai MediaBox làm tròn của native driver là 0,51 pt; oracle vị trí/kích thước mực và PDF A4 phân số vẫn độc lập.
4. Thanh vùng chọn thiếu chỗ và `…` thiếu hành vi: controls dùng chung inline/popover. Rà log phát hiện stack ẩn vẫn bị ép 39 pt gây constraint conflict; `56c1997` giữ fitting width khi ẩn. Full Debug cuối không còn `Unable to simultaneously satisfy constraints`.
5. Reload bảng layer trên từng điểm mask: chỉ invalidation thumbnail khi cần; cache được prune khi đổi tài liệu/xóa lớp, không dùng toàn bộ strokes làm khóa reload hàng.

Mask dùng L8 xám, cache tối đa 16 MiB; chia lại từ paint-dab 32→16 MiB. Tổng quota raster cache vẫn **192 MiB**. Tổng mask 120 MP/262.144 điểm và metadata Paint+Mask 8 MiB được kiểm trước cấp phát. Không ghi toàn bitmap vào History cho mỗi điểm cọ/slider.

## Kiểm thử cuối trên source `56c1997`

Máy **Apple M1 Pro/32 GiB, macOS 27.0.1 (26A434), Xcode 27 (27A266a), arm64**, màn hình Retina. Phiên desktop thông thường, có ứng dụng khác; không máy chuẩn M1/16GB hoặc phiên đo độc quyền.

| Bộ kiểm | Kết quả thực |
|---|---|
| Full Debug | 323 ca: **315 PASS / 1 FAIL / 7 SKIP**; 290 XCTest và 33 Swift Testing |
| Sáu benchmark Release opt-in chạy riêng | **6 PASS / 0 FAIL / 0 SKIP** |
| Inventory duy nhất theo target + test identifier | **321 PASS / 1 FAIL / 1 SKIP**, benchmark thay sáu Debug SKIP; không cộng trùng rerun |
| Ca mới gói thiết yếu | **20 PASS**, gồm 6 Core và 14 App/hosted/render/workflow |
| Rerun sau sửa hidden-options width | **14/14 PASS**, rồi full suite/benchmark chạy lại |
| Release tooling | **18/18 PASS** |
| Project, strings, plist, build, chữ ký local | **PASS**, 844 khóa VI/EN, 617 tham chiếu; Release arm64/minOS14, strict ad-hoc signature |

FAIL duy nhất: `ContentEditingTests.testInstalledVietnameseInputContext`, synthetic Telex nhận `tieengs vieetj ` thay `tiếng việt `. Đối chứng control AppKit nguyên bản đã tái hiện cùng hạn chế synthetic. Giữ ca FAIL; không dùng paste/patch xử lý chuỗi riêng hoặc tắt test để báo suite xanh.

SKIP còn lại: `IDPhotoTests.testRealVisionPortraitPreservesOpaqueForegroundAndExportsTransparentBackground`, thiếu fixture chân dung có giấy phép/opt-in. Không tính test synthetic như bằng chứng qualification chân dung thật.

Lệnh đã chạy:

```sh
./scripts/check.sh
./scripts/benchmark.sh
./scripts/build.sh Release
python3 -m unittest discover -s Tests/ReleaseTooling -v
# Rerun chọn target trước full suite:
xcodebuild ... -only-testing:PhotoAxisAppTests/EssentialToolsLiveTests test
```

Benchmark Release dùng `ENABLE_TESTABILITY=YES`; production Release được rebuild sau đó bằng cấu hình build thường. Cùng source và fingerprint, không đồng nhất UUID binary benchmark với production. Log/xcresult, từng ca và scope ở [bằng chứng](bang-chung/ESSENTIAL-20261010/README.md), [inventory cuối](bang-chung/ESSENTIAL-20261010/FINAL-20261011/test-case-inventory.json).

## Native và đầu ra

Ngày 10/10, VI tối kiểm Open PNG/polygon controls/tạo–đảo mask/Undo/Curves preset/Trước/nhập WB–sharp/Save As; Bảng ảnh dùng ảnh đang mở, chọn bố cục A4 ngang, lưu/đổi tên/xóa preset và xuất PDF. EN sáng mở lại cùng project, giá trị/mask/thumbnail/Brush target giữ đúng. Source `3bd8ecf`, UUID **6ABFF239-FB30-3E74-926B-D7C01402DBB9**; CUA AX/buttons/keyboard có bằng chứng, coordinate clicks lúc đó bị `-10005 noWindowsAvailable`.

Ngày 11/10, final Release UUID **0CC24969-CF13-3D55-83BF-694DE164F3B1** kiểm lại VI tối/EN sáng mở cùng `.paxis` và polygon controls. CUA pointer đã hoạt động: VI ba click→Enter đóng vùng, kéo Brush đen ẩn phần trong polygon→một Undo về Saved, Cmd+D bỏ chọn, kéo điểm giữa Curves→graph/preview đổi→một Undo về Saved. Các screenshot và [5 ca native bổ sung](bang-chung/ESSENTIAL-20261010/FINAL-20261011/native-qa.json) gắn đúng final binary. Chưa toàn ma trận chuột VI/EN/resize tối thiểu thực hoặc latency từ chuột.

Project có CRC hợp lệ/schema6/nguồn `grid-corners.png` đúng từng byte; curve `[0,.18,.5,.82,1]`, nhiệt độ25, sharpen45/1,5/8, mask trắng sau invert/Undo và transform/clip không đổi. Native project trước thử pointer không chứa stroke; không suy từ file đó rằng đã lưu polygon/stroke pointer. [Audit độc lập](bang-chung/ESSENTIAL-20261010/native-output-audit.json).

PDF Bảng ảnh synthetic một trang, MediaBox **841,89 × 595,276 pt**, A4 ngang; render Poppler 100 PPI và xem trực quan: tiêu đề/ghi chú/chú thích có dấu, ảnh, footer 1/1, không thấy cắt hoặc chồng chữ. PDF là trang raster, text extraction rỗng đúng thiết kế. [PDF mẫu đã kiểm](bang-chung/ESSENTIAL-20261010/native-sheet.pdf), [ảnh trang](bang-chung/ESSENTIAL-20261010/native-sheet-page.png). PDF này xuất trên binary trước sửa chiều rộng controls ẩn; Core framework SHA giống final, còn test PDF/Print cuối được chạy lại. Không máy in vật lý.

## Đo hiệu năng và kích thước cuối — 11/10

| Phép đo | Kết quả | Phạm vi |
|---|---|---|
| Mở JPEG 24 MP | max 0.0971 s / 5 lần | Image I/O → worker bitmap dùng được; không SavePanel/desktop present |
| Xuất PNG 24 MP | max 0.3712 s / 5 lần | Worker xuất hoàn tất |
| Xuất PNG 40 MP | 1.4396 s | Fixture synthetic, full-resolution |
| Recovery 5 tab | 10.571 s | 40 MP canvas/120 MP nguồn/50 lớp; goal 30 s đạt |
| Pan/zoom/slider/perspective corner | p95 12.30/11.94/13.38/18.74 ms | 10 lớp, synthetic worker, không latency chuột thật |
| MTKView hosted request→present | p95 48.06 ms; 47.96–54.38 FPS | 147 pan synthetic samples, floating window visible/unoccluded nhưng applicationActive=false/windowKey=false; không chứng nhận 60 FPS |
| Mask+Curves/WB/sharp trên cùng fixture 240×160 | baseline median 1.020 ms → essential 1.582 ms | Debug warm worker, 3 warmup+10 alternating samples; đo chi phí thêm, không khẳng định toàn app nhanh hơn |

Fixture nhỏ dùng derived cache **62.234 byte**, mask L8 **38.400 byte**, cached/uncached byte-exact, clear về0, quota vẫn192MiB. Stress fullquota 5 vòng: decoded cache sau đóng về0 mỗi vòng; high-water RSS lớn nhất **2704.625 MiB**, có allocator/driver retention. Chưa xác nhận không rò rỉ hoặc đủ RAM trên M1/16GB/tải dài hạn.

App regular-file bytes **6,667,012 → 6,967,216**, tăng **4.50%** so với bản19 trên cùng cách đếm. Không thêm mô hình AI hay dependency. Không dùng các số này để tuyên bố FPS/RAM mọi máy được cải thiện.

## Cài local và provenance

Đã đóng ứng dụng trống bằng Cmd+Q; kiểm process absence trước staging và trước thay thế. Copy Release vào app staging, verify; chuyển bản trước sang backup rồi thay app. Có rollback nếu verify thất bại. Không force quit, không đụng tài liệu/recovery/cài đặt người dùng.

Bản cuối **`/Applications/PhotoAxis.app`**,1.0.0(20),UUID `0CC24969-CF13-3D55-83BF-694DE164F3B1`. Version/build/executable/Core/cây file–mode–symlink/strict signature khớp Release. Mở app và Settings thấy build20; giữ Theo hệ thống,Tiếng Việt và đơn vị cm. [Receipt](bang-chung/ESSENTIAL-20261010/FINAL-20261011/local-install-receipt.json).

Build19 được giữ tại `$BUILD_ROOT/InstalledBackups/2026-10-11-125337-build19-before20/PhotoAxis.app`; bản20 trước fix giữ tại `$BUILD_ROOT/InstalledBackups/2026-10-11-130434-build20-before-overflow-fix/PhotoAxis.app`. `$BUILD_ROOT` là `~/Library/Developer/PhotoAxisBuilds/83990cd22abb`, nằm ngoài repo. Không đóng gói app/bộ cài/recovery vào Git.

Fingerprint cuối **`4d512d557cdb392a44e016728f0aa9e83df8d4ffe8680f400bfb001dcf4c4b9a`**; thuật toán và danh sách input trong manifest. Hai QA copies final khớp UUID/Core Release. Hai tập bằng chứng được giữ riêng: root ESSENTIAL-20261010 cho source trước fix; FINAL-20261011 cho source cuối. Commit báo cáo chỉ đổi docs/bằng chứng, không đổi product fingerprint.

## Mục còn thiếu để public và bước tiếp theo

**CHƯA public-ready.** Còn hardware Telex/VNI/composition, VoiceOver thật; macOS14/non-Retina/M1-16GB; dữ liệu scan/chân dung có giấy phép đa dạng; máy in vật lý; ma trận native VI/EN/window size/shortcut/workflow đầy đủ; input-to-present từ chuột, tải dài hạn/quota theo từng công cụ; toàn A01–A43; Developer ID/Hardened Runtime/notarization/staple/Gatekeeper/download/cài sạch. Metal `MDB_MAP_FULL`, QoS/dịch vụ hệ thống còn xuất hiện; không ghi đã chữa hết.

Mốc **19/43 PASS thuộc build3 lịch sử**, không tự tăng từ unit tests. Không push/remote CI/deploy/DMG20 ở chặng này. README/tiến độ/checklist/readiness đã cập nhật trạng thái hiện hành; lịch sử bản cũ có nhãn riêng.

Bước tiếp theo ưu tiên qualification và lỗi còn mở theo [Known issues](../KNOWN_ISSUES.md) và [ma trận](../MA_TRAN_NGHIEM_THU.md), trước khi mở thêm chức năng. Phần cần đầu vào bên ngoài là fixture chân dung có quyền sử dụng, thiết bị/macOS đích/máy in và tài khoản ký Apple; công việc local độc lập không cần hỏi lại phạm vi E01–E05/Q01 đã chốt.

[Hướng dẫn](../HUONG_DAN_CONG_CU_THIET_YEU.md) · [Đặc tả gói](../DAC_TA_TINH_NANG_THIET_YEU.md) · [Tiến độ](../TIEN_DO_TRIEN_KHAI.md) · [Bằng chứng](bang-chung/ESSENTIAL-20261010/README.md).
