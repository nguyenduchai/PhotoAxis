# Gỡ tính năng ít dùng và cài build 31 — DONE local, 30/11/2026

**ViePhoto 1.0.0 (31) đã build, kiểm thử, cài và mở tại `/Applications/ViePhoto.app`; chỉ còn một app.**

- **Đã gỡ** theo duyệt của người dùng: A1 scan hàng loạt; A4 thiết lập đã lưu và sao chép/dán chỉnh ảnh; A5 lấy mẫu vùng xám; A6 menu Văn bản; A7 mục Khôi phục luôn mờ; A8 trang Hiệu năng; A9 nhận diện `.paxcase`; B6 bán kính và ngưỡng làm nét.
- **Kiểm tra:** check.sh Core 27/27, App 261 = 251 PASS / 10 SKIP / 0 FAIL; benchmark 6/6; công cụ phát hành 18/18.
- `releaseReady=false`; chưa push.

[Báo cáo](bao-cao/GO_TINH_NANG_IT_DUNG_2026-11-30.md) · [Receipt](bao-cao/bang-chung/GO-TINH-NANG-20261130/local-install-receipt-build31.json).

---

# Đổi tên ViePhoto, trang chủ, rà bố cục và cài build 30 — DONE local, 19–20/11/2026

**ViePhoto 1.0.0 (30) đã build, kiểm thử, cài và mở tại `/Applications/ViePhoto.app`; chỉ còn một app.**

- **Phạm vi:** trang chủ mới; đổi tên toàn bộ sang ViePhoto (bundle ID, `.viephoto`, chuyển dữ liệu cũ); icon Liquid Glass; rà kích thước và khoảng cách (70 → 0 lỗi theo test quét); tên tệp dài hiển thị gọn trong tab và tiêu đề.
- **Kiểm tra:** check.sh Core 27/27, App 264 = 253 PASS / 11 SKIP / 0 FAIL, 0 cảnh báo constraint; benchmark 6/6.
- **Dọn:** đã xóa PhotoAxis.app (build 26), backup tạm build 28, bản trùng Debug/Release, `~/Library/Developer/PhotoAxisBuilds` (khoảng 16 GB, đã được đồng ý), cache cũ và các mục LaunchServices cũ.
- `releaseReady=false`; chưa push.

[Báo cáo bố cục](bao-cao/BO_CUC_KICH_THUOC_2026-11-20.md) · [Đổi tên](bao-cao/DOI_TEN_VIEPHOTO_2026-11-20.md) · [Trang chủ](bao-cao/TRANG_CHU_2026-11-19.md) · [Receipt](bao-cao/bang-chung/BO-CUC-20261120/local-install-receipt-build30.json).

---

# Liquid Glass native và cài build 26 — DONE local, 19/11/2026

**PhotoAxis 1.0.0 (26) đã build, kiểm thử, cài và mở tại `/Applications/PhotoAxis.app`; chỉ còn một app.** Triển khai mockup Liquid Glass đã duyệt: cửa sổ full-size content, canvas tràn viền với vùng an toàn của viewport, các viên kính nổi (`GlassSurface`), độ rộng bảng phải mặc định 360 pt. check.sh App 257 = 246 PASS / 11 SKIP / 0 FAIL, Core 34/34, 0 cảnh báo constraint, benchmark 6/6. Mã nguồn chưa commit; `releaseReady=false`. [Báo cáo](bao-cao/LIQUID_GLASS_2026-11-19.md) · [Receipt](bao-cao/bang-chung/LIQUID-GLASS-20261119/local-install-receipt-build26.json).

---

# Đánh giá giao diện/thuật toán và cài build 25 — DONE local, 12–19/11/2026

**PhotoAxis 1.0.0 (25) đã build, kiểm thử, cài và mở tại `/Applications/PhotoAxis.app`; chỉ còn một app.** Build 25 (19/11/2026, chiều): kiểm Bảng ảnh với ảnh và PDF thật, sửa vị trí ảnh so với chú thích và danh sách ảnh 2 dòng, chụp panel 420 pt. check.sh 256 = 246 PASS / 10 SKIP / 0 FAIL, benchmark 6/6. [Receipt cài 25](bao-cao/bang-chung/DANH-GIA-20261112/local-install-receipt-build25.json).

Build 24 (19/11/2026, sáng): Bốn đợt cải tiến hiệu năng/giao diện, gỡ mô-đun Điều tra, kiểm tiếng Anh qua Cài đặt, đo độ trễ con trỏ thật, kiểm 1100×700 sáng/tối VI/EN và sửa bố cục panel/hàng nút. Chi tiết số đo trước/sau ở báo cáo.

- check.sh Core 25/25; App 255 = 245 PASS / 10 SKIP / 0 FAIL; 0 cảnh báo constraint; benchmark 6/6; build.sh Release PASS.
- Cài: backup tạm build 23 (hash khớp receipt cũ) → staging → thay; version/build 24, strict signature, cây file khớp bản Release (`22f5c8a3…`). Mở app: màn hình chào tiếng Việt, Giới thiệu "1.0.0 (24)"; thoát bình thường. Sau xác minh đã xóa backup tạm và 2 bản trùng Debug/Release (28.453.261 byte logic), gỡ 5 mục LaunchServices cũ trỏ tới đường dẫn tạm đã mất.
- Mã nguồn **chưa commit** theo yêu cầu người dùng; `releaseReady=false`; không DMG/push/deploy.

[Báo cáo](bao-cao/DANH_GIA_GIAO_DIEN_THUAT_TOAN_2026-11-12.md) · [Receipt cài 24](bao-cao/bang-chung/DANH-GIA-20261112/local-install-receipt-build24.json).

---

# Dọn phiên bản local — DONE, 10/11/2026

Theo yêu cầu mới, **chỉ giữ PhotoAxis 1.0.0 (23) tại `/Applications/PhotoAxis.app`**. Đã xóa 158 app QA/review/backup/trung gian/trùng (gồm một bundle không hoàn chỉnh) và 41 gói cũ: 33 DMG, 6 source archive, 2 website preview ZIP. Tổng dung lượng tệp logic đã dọn 1.292.430.246 byte, không đồng nhất với dung lượng APFS vật lý được giải phóng. Không tạo build hoặc DMG mới.

- Version/build, cây file/mode/symlink và strict signature của app giữ lại khớp receipt build 23 trước/sau; 41 hash bằng chứng Mở tệp lịch sử vẫn PASS. Scan local, Spotlight và LaunchServices chỉ còn app chính, không còn gói PhotoAxis trong phạm vi đã kiểm.
- Giữ source/Git, tài liệu, fixture, log và xcresult. Không có process PhotoAxis khi dọn; không launch/quit/force quit hoặc tác động tài liệu/recovery/preferences.
- **Quy tắc build sau:** kiểm thử và cài an toàn bản mới nhất vào Applications; backup chỉ tạm thời trong lúc thay, dọn khi bản mới được xác minh và chạy được. Sau bàn giao chỉ giữ app chính và, nếu có đóng gói, bộ cài hiện hành cùng source/checksum. Quy tắc mới thay yêu cầu giữ backup lâu dài; receipt lịch sử không cam kết binary/backup cũ còn tồn tại sau đợt này.
- Đã cập nhật bối cảnh chung/hướng dẫn build và ghi nhớ theo yêu cầu. `releaseReady=false` giữ nguyên; không chạy lại test ứng dụng, không push, publish hoặc đổi website.

[Báo cáo và quy tắc](bao-cao/DON_PHIEN_BAN_CU_2026-11-10.md) · [Receipt và danh sách đã xóa](bao-cao/bang-chung/CLEANUP-20261110/cleanup-receipt.json).

---

# Tối ưu mở tệp — build 23; kiểm 12/10, chốt 14/10/2026

**DONE triển khai, đo trước/sau, kiểm hồi quy và cài PhotoAxis 1.0.0 (23) vào Applications.** `.paxis` chỉ giải mã JSON một lần; nguồn ảnh chỉ hash một lần. Cùng nội dung còn trong cache được dùng lại bitmap đã xác minh. Workspace mở ảnh có ba lần cập nhật thay vì năm và thấy trạng thái đã lưu ngay lần hiển thị đầu. Giữ cache 256 MiB, quota, type/EXIF/P3/alpha, CRC/SHA, cancellation, nguồn nhúng và Save đúng định dạng.

- Năm lượt Release, cùng hash fixture: JPEG 24 MP qua bitmap hoàn tất100,39→96,69 ms (−3,7%); PNG noise24MP810,40→756,02 ms (−6,7%); reader dự án bốn lớp cọ/131.072 điểm751,20→366,51 ms (−51,2%). Cache ấm nhập lại cùng JPEG75,41→4,35 ms và PNG786,05→51,15 ms. Đây là worker/reader với filesystem–GPU đã ấm, không phải cold-disk hoặc chọn tệp→desktop frame. Tab-ready JPEG73,97→75,24 ms gần như không đổi; giảm 40% lần cập nhật không đồng nghĩa tăng tốc40% UI.
- Full Debug 341: **332 PASS / 0 FAIL / 9 SKIP**; hai ca Release mở/xuất thực sự PASS. Inventory duy nhất **334 PASS / 0 FAIL / 7 SKIP**, không cộng baseline/targeted/rerun. Sáu ca hồi quy mới,18 tooling, Release/project/plist,848 khóa VI–EN/617 tham chiếu và strict ad-hoc PASS. Positive Vision fixture có provenance chạy trong full Debug. Bảy SKIP cuối gồm năm benchmark khác và hai Telex unavailable; FAIL Telex21 chưa chứng minh đã sửa.
- Cache provenance mới FAIL trước sửa với hai assertions trên `7d97bdd`; bản `e958c03` chỉ reuse entry đã xác minh cho import/asset dự án. Ca này PASS trong full Debug cuối. Native trên binary cuối: JPEG 24 MP/cùng bytes path khác, .paxis bốn lớp cọ, PNG alpha, chỉnh−1/⌘S PNG Dirty→Saved PASS. Canvas/layers đã xem; source JPEG/project không đổi khi mở. Lỗi pipe Sky của lượt đầu được nối lại; các ca đều lặp trên bản cuối.
- Source **`e958c03`**, UUID **7CFB4D22-14C7-31CD-9814-4DDA8BCBB0BC**. Bản cài version/executable/Core/cây file/mode/symlink/strict signature khớp Release; backup22 và interim23 giữ riêng. Main workspace trống, quit bình thường và process vắng trước thay cuối; không force quit/save/discard hoặc sửa recovery/preferences. Native Settings23/VI/Theo hệ thống/cm đã kiểm 12/10. Payload chỉ tăng 2.608 byte (+0,04% làm tròn) so22; chưa nhận giảm RAM.
- **`releaseReady=false`**. Còn full native/cold-open/máy đích/IME phần cứng/VoiceOver/resize/máy in/dataset/quota/tải dài hạn/ký-notary/cài sạch. Final Debug 0 constraint warning,692 `MDB_MAP_FULL` occurrences và hai runtime QoS warnings;19/43 PASS build 3 là lịch sử. Không push/remote CI/Pages/DMG23.

[Báo cáo](bao-cao/TOI_UU_MO_TEP_2026-10-12.md) · [Số đo](bao-cao/bang-chung/OPEN-FILE-20261012/comparison.json) · [341 ca](bao-cao/bang-chung/OPEN-FILE-20261012/test-case-inventory.json) · [Bằng chứng](bao-cao/bang-chung/OPEN-FILE-20261012/README.md) · [Receipt cài 23](bao-cao/bang-chung/OPEN-FILE-20261012/local-install-receipt.json).

Đối chiếu độc lập ngày 14/10: Applications/Release/fingerprint nguồn và backup22/interim23 vẫn khớp. Giữ nguyên kết quả chạy/cài 12/10; chỉ đọc khi hoàn thiện bàn giao, không thao tác phiên người dùng hiện tại. Các mục dưới giữ lịch sử từng build và phạm vi kiểm.

---

# Lưu đúng định dạng — build 22, chốt 12/10/2026

**DONE triển khai, kiểm đầu ra và cài PhotoAxis 1.0.0 (22) vào Applications.** Lưu/⌘S ghi PNG/JPEG/HEIC/HEIF/.paxis vào tệp đang mở. Lưu thành có bộ chọn native, đổi tên/vị trí/định dạng và cập nhật tab/tiêu đề. Tài liệu mới mặc định .paxis, clipboard mặc định PNG. Theo yêu cầu mới đã duyệt, Lưu ảnh có chỉnh sửa ghi đè nguồn ngoài; asset nhúng, model, schema và History vẫn giữ nguyên. [Hướng dẫn](HUONG_DAN_LUU_DUNG_DINH_DANG.md).

- Full Debug bản cuối source `06115b7`: **334 ca: 326 PASS / 0 FAIL / 8 SKIP**. Chín ca SaveFormat mới và sáu ProjectDocument hồi quy PASS; 18 tooling, Release, project/plist, 848 khóa VI–EN/617 tham chiếu và strict ad-hoc signature PASS. Không cộng rerun hoặc benchmark build21 vào build22.
- Tám SKIP: sáu benchmark Release opt-in không chạy chặng này, hai Telex do nguồn nhập không khả dụng. Không sửa IME hoặc test; FAIL Telex build21 chưa chứng minh đã sửa. Một fixture NASA Vision thực sự PASS trong run hiện tại. Log còn 676 `MDB_MAP_FULL` occurrences, hai QoS runtime warnings và không có constraint warning.
- Native Release22 tiếng Việt: direct Save PNG/JPEG/HEIC, Save As/Cancel/mặc định định dạng/tên tab–cửa sổ/project reopen PASS. ImageIO/ZIP audit xác minh định dạng, kích thước, 72 PPI; PNG alpha, JPEG orientation chuẩn hóa, nguồn .paxis nguyên byte và phơi sáng−0,5 giữ lại. Sửa lỗi tiêu đề cửa sổ còn tên cũ sau Save As.
- Source **`1b2ddfb` + `06115b7`**; Release UUID **D0EE2156-D9CC-3997-AFE1-CEB64A234822**. Bundle 7.042.336 byte regular files, tăng 1,08% so21; không dependency mới. Release/installed version, executable, Core, cây file và chữ ký strict khớp nhau. Ban đầu hoãn cài vì hai tài liệu cá nhân chưa lưu; sau hai lần xác nhận process đã ngừng, mới thay app. Không tự quit/save/discard hoặc thay recovery/preferences. Backup21 giữ riêng. Native Settings hiện22, giữ VI/Theo hệ thống/cm; màn hình chào trống. Không suy diễn cách phiên trước kết thúc hoặc các tài liệu đó đã được lưu ra sao.
- **`releaseReady=false`**. Full native, IME phần cứng, resize, VoiceOver, máy đích, máy in, dataset/quota, tải dài hạn, Developer ID/notarization/cài sạch còn mở; 19/43 PASS build3 là lịch sử. Không push/remote CI/Pages/DMG22.

[Báo cáo](bao-cao/LUU_DUNG_DINH_DANG_2026-10-11.md) · [Bằng chứng](bao-cao/bang-chung/SAVE-FORMAT-20261011/README.md) · [334 ca](bao-cao/bang-chung/SAVE-FORMAT-20261011/test-case-inventory.json) · [Receipt cài22](bao-cao/bang-chung/SAVE-FORMAT-20261011/local-install-receipt.json).

Các mục bên dưới là lịch sử riêng từng build và phạm vi kiểm.

---

# Kiểm thử toàn ứng dụng và debug — build 21, 11/10/2026

**DONE đợt tester hiện hành: đã chạy toàn bộ ca tự động, sửa hai lỗi vùng chọn, kiểm đầu ra và tự cài PhotoAxis 1.0.0 (21) vào Applications.** Gói thiết yếu T01–T03 vẫn hoàn tất local; không mở rộng phạm vi tính năng.

- Full Debug **325 ca:318 PASS/1 known synthetic Telex FAIL/6 benchmark SKIP**; sáu benchmark Release thực sự chạy PASS. Join target+identifier thành **324 PASS/1 FAIL/0 SKIP**, không cộng rerun. 18 release-tooling/Release/project/plist/844 khóa VI–EN/617 references/strict ad-hoc signature PASS.
- Hai ca mới trước sửa FAIL (8 assertions), sau sửa PASS: Esc hủy gesture mới giữ vùng đã chọn; ⌘D dừng tracking, mouse-up muộn không dựng lại vùng. Native polygon VI/EN trên Release21 PASS. Esc khi không có gesture vẫn bỏ chọn.
- Fixture chân dung NASA có provenance ngoài Git đã chạy Vision thật PASS; 579.713 opaque pixel giữ nguyên, ImageIO audit độc lập maxdifference0. Mục thiếu fixture build20 được giải quyết trong phạm vi một ảnh, chưa qualification chân dung/phông xanh đa dạng.
- Native VI tối/EN sáng: vùng chọn, preview-che/output guard/Undo–Redo, OCR whole+ROI/TXT, Bảng ảnh ba ảnh/hai trang/preset/PDF, In hai ảnh/PDF, bảy nhóm Cài đặt/theme/search, Save–Open VI–EN byte exact, Quit Cancel hai tab PASS theo scope. Đã render/xem mọi trang PDF. Resize thật gửi drag nhưng geometry không đổi: **CHƯA KIỂM CHỨNG**, không lấy tool success làm PASS.
- Đo Release: mở24MP max0.1012s, PNG24MP max0.3854s, PNG40MP1.4361s, recovery5tab10.5712s. Hosted48.22–54.36FPS/p9543.00ms, synthetic/non-key; chưa chứng nhận native60FPS/M1-16GB/longrun. Cache decoded về0 sau5vòng; Metal `MDB_MAP_FULL` và một QoS runtime warning còn. Full Debug/benchmark0constraintwarning.
- Source **`ae5f965`**; installed UUID **`ACCA4E72-0C86-3AD0-B6FE-1CFFD3004DEB`**. Version/executable/Core/cây file/chữ ký strict khớp Release; app mở, Settings thấy21, giữ VI/Theo hệ thống/cm. Backup20 và19 giữ ngoài Git; main workspace trống và quit bình thường trước thay, không force quit.
- **`releaseReady=false`**. Hardware Telex/VNI/VoiceOver/full native–resize/macOS14/non-Retina/M1-16GB/máy in/dataset–quota/tải dài hạn/đầy đủ A01–A43/DeveloperID–notary/cài sạch chưa đóng. 19/43 làbuild 3 lịch sử. Không push/CI remote/website/DMG21 trong chặng này.

[Báo cáo đầy đủ](bao-cao/KIEM_THU_TOAN_UNG_DUNG_2026-10-11.md) · [Bằng chứng](bao-cao/bang-chung/TESTER-20261011/README.md) · [325 ca](bao-cao/bang-chung/TESTER-20261011/test-case-inventory.json) · [43 qualification](bao-cao/bang-chung/TESTER-20261011/acceptance-qualification.json) · [Receipt cài](bao-cao/bang-chung/TESTER-20261011/local-install-receipt.json).

Các mục bên dưới là lịch sử theo build/binary/phạm vi tại thời điểm ghi.

---

# Gói thiết yếu hoàn tất local — build 20, 11/10/2026

**DONE T01–T03: đã triển khai, kiểm thử/debug và tự cài PhotoAxis 1.0.0 (20) vào Applications.** E01 vùng chọn đa giác/E02 mask lớp ảnh, E03 Curves/E04 cân bằng trắng/E05 làm nét–Trước/Sau, Q01 mẫu bố cục Bảng ảnh. Một workspace native/offline, dùng nhóm/panel hiện có. [Hướng dẫn](HUONG_DAN_CONG_CU_THIET_YEU.md).

- Full Debug cuối 323 ca: 315 PASS/1 known Telex FAIL/7 SKIP; sáu benchmark Release riêng 6 PASS. Inventory duy nhất **321 PASS/1 FAIL/1 portrait-fixture SKIP**, không cộng rerun. 20 ca mới/14 ca hồi quy/18 policy/Release/project/plist/844 khóa VI/EN–617 tham chiếu/chữ ký strict PASS.
- Đã sửa WB sRGB→linear, mask trắng fractional-preview edge, In thừa kế hướng giấy, vùng chọn overflow/constraint stack ẩn và reload layer trên từng điểm mask. Full Debug cuối không còn constraint warning. Cache 192 MiB giữ nguyên, mask L8 chia quota 16 MiB; không engine/dependency/mô hình AI mới.
- Native VI tối/EN sáng Save/Open/mask/preset/Bảng ảnh PDF được kiểm với UUID trước fix riêng. Final native VI pointer polygon/Brush trên mask/kéo Curves+Undo và EN mở lại/labels PASS, cùng 5 ca bổ sung. PDF synthetic A4 ngang được render/xem; nguồn project nguyên byte. Không coi các ca này là full native acceptance mọi cửa sổ/máy.
- Đo cuối M1 Pro/32 GiB/macOS 27: mở 24 MP tối đa 0,0971 s / PNG 24 MP tối đa 0,3712 s; PNG 40 MP 1,4396 s; recovery 5 tab 10,571 s. Hosted pan 47,96–54,38 FPS / p95 48,06 ms, synthetic/nền, chưa chứng nhận 60 FPS từ chuột thật hoặc M1/16GB. Dung lượng app tăng 4.50% so với 19.
- Source `3bd8ecf` + `56c1997`; installed UUID **`0CC24969-CF13-3D55-83BF-694DE164F3B1`**, version/executable/Core/cây file/mode/symlink/signature khớp Release. App đã mở, Settings thấy 20; giữ Theo hệ thống/VI/cm. Backup 19 và 20 trước sửa giữ ngoài repo; không tài liệu người dùng mở khi cập nhật, không force quit.
- **`releaseReady=false`**. Hardware IME/fixture chân dung/VoiceOver/máy đích/full native–resize/máy in/tải dài hạn/Metal–QoS/full A01–A43/ký–notary/cài sạch vẫn mở; 19/43 là build 3 lịch sử. Không push/remote CI/deploy/DMG 20 trong chặng này. Bước tiếp theo là qualification các gate còn mở, không tự mở rộng tính năng ngoài gói đã chốt.

[Báo cáo chi tiết](bao-cao/CONG_CU_THIET_YEU_2026-10-10.md) · [Bằng chứng](bao-cao/bang-chung/ESSENTIAL-20261010/README.md) · [Inventory cuối](bao-cao/bang-chung/ESSENTIAL-20261010/FINAL-20261011/test-case-inventory.json) · [Receipt cài](bao-cao/bang-chung/ESSENTIAL-20261010/FINAL-20261011/local-install-receipt.json).

Các mục bên dưới là lịch sử theo chặng và trạng thái tại thời điểm ghi.

---

# Chốt gói thiết yếu cho công việc — 10/10/2026 (lịch sử trước triển khai)

**DONE chốt phạm vi; TODO triển khai.** Theo yêu cầu tránh phình ứng dụng, thu gọn đề xuất Photoshop thành năm bổ sung: **E01 vùng chọn đa giác**, **E02 mặt nạ lớp ảnh**, **E03 Curves RGB tổng hợp**, **E04 cân bằng trắng**, **E05 làm nét có kiểm soát**; thêm **Q01 mẫu bố cục Bảng ảnh** trong công cụ hiện có. T01 vùng chọn/mặt nạ → T02 chỉnh ảnh → T03 mẫu Bảng ảnh. Đã ghi giới hạn, tiêu chí dữ liệu/hiệu suất và các phần nằm ngoài gói; thay thế gói ba chặng rộng từng đề xuất trong cuộc trò chuyện.

- Giữ các công cụ hiện có OCR/Bảng ảnh/Làm mờ-che/Scan/ảnh thẻ/In/Brush/Clone; không dựng menu Điều tra hoặc workspace thứ hai.
- Không triển khai Gradient/blend/styles/nhóm lớp/healing/warp/PSD/RAW/AI trong gói này. Bảng ảnh tự dàn trang đáp ứng nhu cầu lập bảng, thay vì bổ sung hệ thống thiết kế nhiều lớp.
- Chặng này chỉ cập nhật và kiểm tra tài liệu/liên kết/phạm vi; **chưa sửa source ứng dụng, chưa có kiểm thử native cho E01–E05/Q01**. Build19, số ca test và gate public bên dưới không đổi; không build/cài lại khi chỉ chốt tài liệu.

[Phạm vi đã chốt và tiêu chí triển khai](DAC_TA_TINH_NANG_THIET_YEU.md). Chặng đầu tiên khi giao triển khai/tiếp tục gói này: **T01**.

---

# Cài đặt và nền mở đầu — build 19, 08/10/2026

**DONE triển khai native, kiểm thử và tự cài PhotoAxis 1.0.0 (19) vào Applications.** Phương án Cài đặt đã được người dùng chốt: bảy nhóm, sidebar/tìm kiếm VI/EN không dấu, hàng tùy chọn thẳng cột, Sáng/Tối/Theo hệ thống, tự lưu và reset từng nhóm. Thêm gợi ý công cụ, zoom ban đầu, mặc định In, preview ưu tiên độ mượt và tra cứu phím tắt từ menu. Nền mở đầu native tông than xanh đổi theo theme, chỉ hiện khi chưa mở tài liệu.

- Full Debug **303 ca:295 PASS/1 known Telex FAIL/7 SKIP** (bao gồm 33 Swift Testing Core PASS; 6 benchmark và 1 portrait Vision opt-in skip). **8 ca mới PASS**, **29/29 hồi quy cuối PASS**, **18/18 release tooling PASS**. Release/project/plist/803 khóa VI–EN/598 references/strictsignature PASS. Không gọi full suite xanh hoàn toàn.
- Preview tương tác trên fixture nhỏ giảm **43,75% pixel** (960.000→540.000); median worker full-run **1,611→1,490 ms**, preview sau dừng khớp byte fullquality. Chưa chứng nhận FPS native/máy đích hay RAM.
- Native Release VI kiểm bảy nhóm/theme/tìm không dấu/lề In validation→⌘P/artwork; EN kiểm Interface sáng/tìm recovery. Bản cài mở lại thành công, Settings hiện (19), theme Theo hệ thống và đơn vị cm cũ vẫn đọc đúng. Không đổi model/nguồn/History/schema; print defaults không tự gửi job giấy.
- Source **`0323f00`**, nhánh `codex/full-app-qa`; installed UUID **`C14CC4A2-42B8-31BC-982A-68B2BD6AF47E`**. Version/build/executable/Core/câyfile/mode/symlink/signature khớp Release. Backup build18 được giữ ngoài repo; không có tài liệu người dùng mở trước Quit/cập nhật.
- Không push/CI remote/deploy/DMG19 trong chặng này; **`releaseReady=false`**. Telex/VNI thật/VoiceOver thật/máyđích/benchmark opt-in/printer/kýnotary/cài sạch và nghiệmthu đầyđủ vẫn mở; 19/43 là mốc build3 lịch sử. Mẫu Bảng ảnh đặt tên và nhập/xuất cài đặt vẫn là ý tưởng sau này.

[Hướng dẫn](HUONG_DAN_CAI_DAT.md) · [Báo cáo triển khai](bao-cao/CAI_DAT_NEN_MO_DAU_2026-10-08.md) · [Bằng chứng](bao-cao/bang-chung/SETTINGS-20261008/README.md) · [Receipt cài](bao-cao/bang-chung/SETTINGS-20261008/local-install-receipt.json).

Các mục bên dưới là lịch sử theo chặng, bao gồm bản đề xuất trước khi được chốt.

---

# Thiết kế lại Cài đặt — 08/10/2026

**DONE bản đề xuất và kiểm tra bản xem trước; chưa triển khai vào ứng dụng.** Đề nghị bảy nhóm theo hành vi, sidebar/tìm kiếm, hàng tùy chọn thẳng cột, Sáng/Tối/Theo hệ thống, phạm vi áp dụng rõ và khôi phục từng nhóm. P1 mới: tìm kiếm, công tắc gợi ý công cụ, zoom khi mở ảnh, mặc định In và tra cứu phím tắt; P2 preview cần đo tác động trước khi triển khai.

- Bản tương tác kiểm bảy nhóm ở DOM 736 px và 301–320 px, không overflow/control ra ngoài root; theme, tìm kiếm không dấu, phụ thuộc PNG/JPEG/lưới và reset đúng nhóm PASS. Cú pháp/dung lượng/console PASS theo phạm vi. Đây là kiểm tra thiết kế; native VI/EN/VoiceOver/UserDefaults/In/Xuất mới **CHƯA KIỂM CHỨNG**.
- Không sửa source ứng dụng/build/schema hoặc cài lại Applications. Build18 và gate public bên dưới giữ nguyên. Sau khi chốt sẽ triển khai native, kiểm tra và tự cập nhật Applications theo ủy quyền.
- [Phương án chi tiết](DE_XUAT_CAI_DAT_2026-10-08.md) · [Báo cáo](bao-cao/THIET_KE_CAI_DAT_2026-10-08.md) · [Bằng chứng](bao-cao/bang-chung/SETTINGS-DESIGN-20261008/README.md).

---

# Kiểm thử toàn ứng dụng và debug — build 18, 07/10/2026

**Đã chạy toàn bộ 295 ca tự động hiện có, sửa 6 lỗi và cài Release 1.0.0 (18) vào Applications.** Full Debug: **288 PASS / 1 FAIL Telex / 6 SKIP benchmark opt-in**; sáu benchmark Release chạy riêng **6 PASS**, hợp identifier duy nhất **294 PASS / 1 FAIL**. Không bỏ lỗi hoặc cộng hai lần benchmark. 8 ca mới PASS; 19 ca In và 18 release-policy PASS. Project/plist/755 khóa VI–EN/581 references/Release PASS.

- Sửa đầu ra Save/Export/Print khi preview che/tách nền chưa chốt; chiều rộng sai làm kẹt Fit/Actual; giải thích gap dấu cắt thực; trạng thái PDF bảng ảnh; trạng thái OCR sau mở ảnh; hướng dẫn Tẩy. Native regression/workflow build16/17 và kiểm cuối build18 được ghi riêng UUID.
- Native cuối trên app cài: mở lại dự án 5 lớp/Saved, Tẩy VI/EN, OCR ready, Print Fit/Actual/gap/PDF 4×6 sáu bản, bảng ảnh native PDF hai trang/thông báo đúng, guard ba shortcut rồi Cancel/Saved. Build17 còn kiểm Sáng/Tối/Theo hệ thống, Brush→Undo/Redo, Clone Option-Return, Eraser→SaveAs. Audit Poppler/pypdf/NumPy/ZIP/SHA đạt theo scope; nguồn mẫu không đổi.
- OCR toàn fixture đúng bốn dòng; ROI loại dòng ngoài vùng nhưng sai một dấu (**PARTIAL**). Đối chứng AppKit nguyên bản cũng không chuyển Telex với synthetic NSEvent; ca gốc vẫn FAIL, hardware Telex/VNI chưa chứng nhận. Metal `MDB_MAP_FULL` và một QoS warning ở full cuối còn. Máy in ngoại tuyến; không gửi job giấy.
- Benchmark cuối: open24MP max0,094s; PNG24MP max0,357s; recovery5tab10,62s; PNG40MP1,33s; worker p95 khoảng9,12–16,22ms; floating hosted147samples/49,21–56,15FPS/p9539,11ms. Cache decoded về0 sau5vòng; RSS đỉnh khoảng2685,81MiB, không chứng nhận leak-free hoặc M1-16GB/native60FPS.
- App/Release version/build/UUID/executable/Core/tree/strictsignature khớp, backup build17 giữ ngoài repo. [Receipt cài](bao-cao/bang-chung/TESTER-20261007/local-install-receipt.json). Source sản phẩm `e91fd0d`, nhánh `codex/full-app-qa`. Không push/CI remote/deploy; `releaseReady=false`, 19/43 vẫn mốc build3 lịch sử. Fullnative/macOS14/non-Retina/M1-16GB/quota/ảnh thực/IME/printer/kýnotary/cài sạch còn mở.

- DMG build18/source GPLv3/checksum đã giao Downloads; mount/payload/license/SOURCE/detach/hash/source203inputs PASS. [Receipt bàn giao](bao-cao/bang-chung/TESTER-20261007/delivery-receipt.json).

[Báo cáo đầy đủ](bao-cao/KIEM_THU_TOAN_UNG_DUNG_2026-10-07.md), [inventory 295 ca](bao-cao/bang-chung/TESTER-20261007/test-case-inventory.json), [bằng chứng](bao-cao/bang-chung/TESTER-20261007/README.md). Các mục bên dưới là lịch sử theo build, không mô tả bản hiện tại.

---

# In ảnh và bảng ảnh — build15, 07/10/2026

**DONE triển khai/kiểm thử/cài local; final manual native đang BLOCKED_EXTERNAL do Mac khóa.** Tệp→In…/⌘P in snapshot tài liệu, preview tự cập nhật, khổ/chiều giấy, fit/kích thước thực/customcm, 1–100ảnh/trang, lề/khoảng cách/dấu cắt; nativeprinter và SavePDF. Bảng ảnh có nút In/⌘P theo ngữ cảnh, nativePDFKit preview/range/copies. Không sửa model/History/nguồn; lớp ẩn không vào output.

- Full cuối **287ca:280PASS/1knownTelexFAIL/6opt-inSKIP**; **16ca In mới PASS**, có nativeprinter→PDF3cm và PDFKit3trang; positiveVision hồi quy PASS. Release/18policy/project/751khóaVIEN–577refs/strictsignaturearm64minOS14 PASS. MetalMDB_MAP_FULL/2QoSwarnings vẫn ghi nhận.
- NativeVI trên Applications trước guard cuối đã kiểm3×4/PPI/⌘P/live8ảnh/100reject/marks/SavePDF/nativeprinter/nativeSavePDF/giữSaved/cancel/quit. Poppler300DPI/pypdf/NumPy PASS2PDF8ảnhA4, đúng raster354×472/ink cóantialias≤2px/khônglớpẩn; nguồn ZIP/SHA giữ nguyên. Sau đó thêmguardN-up/scale vàthôngbáoPDF; renderer/preview không đổi. **Chưa finalmanualVIEN/UIBảngảnh vìMaclock**, đã yêu cầu chủ máy mở khóa. Printerngoại tuyến, không gửi jobgiấy.
- **Đã tự cài1.0.0(15) vào `/Applications/PhotoAxis.app`**, finalUUID`DC5D2926-0756-3663-A59A-8355C3C437A3`, câyfile khớpRelease/strictcodesign. Build14 backup, build15preview cũng giữ riêng; khôngforcequit/bỏdocuser. Khởi chạy lại finalnative chưa kiểm doMaclock. [Receipt cài](bao-cao/bang-chung/PRINT-20261007/local-install-receipt.json).
- [Hướng dẫn](HUONG_DAN_IN.md), [đặc tả](DAC_TA_IN.md), [báo cáo](bao-cao/IN_2026-10-07.md), [bằng chứng](bao-cao/bang-chung/PRINT-20261007/README.md). Source sản phẩm `40fa11e` trên nhánh `codex/native-print`; DMG/sourceGPL/checksum build15 đã có trongDownloads;mount/tree/hash/GPL/source203inputsPASS. [Receipt bàn giao](bao-cao/bang-chung/PRINT-20261007/delivery-receipt.json). Khôngpush/deploy/public; `releaseReady=false`;19/43 làbuild3lịch sử, gateIME/máyđích/fullacceptance/quota/driver/printervật lý/ký/cài sạch vẫn mở.

---

# Tách nền, phông xanh và ảnh thẻ — build 14, 07/10/2026

**DONE: đã triển khai, kiểm thử và cài local.** Trang **Ảnh thẻ** dùng lớp ảnh đang chọn, với Vision tự động trên máy hoặc lọc phông xanh lá, xanh dương và lấy mẫu màu. Có nền trong suốt, xanh, trắng hoặc tùy chọn; preview trực tiếp. Chốt một lớp raster mới, giữ ảnh gốc ẩn và một lần Undo. Tạo tài liệu 3×4 hoặc 4×6 cm, 300 PPI, giữ đúng tỷ lệ; dùng Di chuyển để căn đầu/vai. Không vẽ lại khuôn mặt hay gửi ảnh qua cloud. [Hướng dẫn](HUONG_DAN_ANH_THE.md), [đặc tả](DAC_TA_ANH_THE.md).

- Source sạch `11f6aaf`, nhánh `codex/id-photo-cutout`. Bộ cuối **271 ca: 264 PASS / 1 FAIL Telex đã biết / 6 SKIP opt-in**. **13 ca mới PASS**, có Vision thật; 24 ca Utility/Workspace liên quan PASS. 18 policy tests, Release/ad-hoc/arm64/minOS14, project và 716 khóa VI/EN/560 tham chiếu PASS. Metal `MDB_MAP_FULL` và 2 QoS warnings còn trong evidence.
- Native VI đã kiểm preview xanh/trắng/trong suốt, chốt, Undo/Redo, lưu/xuất, slider/lấy mẫu phông và 3×4. EN đã kiểm mở lại/menu/tạo/lưu/xuất 4×6. Audit byte/SHA/CRC và PNG toàn bộ RGBA khớp lớp đã chốt; preset 354×472/472×709, PPI và tỷ lệ đúng. QA copy trước sửa tooltip có UUID khác, được ghi riêng; bản cuối trong Applications đã kiểm Vision/tạo/lưu 3×4 và về Welcome.
- **Đã tự cài 1.0.0 (14) vào `/Applications/PhotoAxis.app`**, UUID `4160D0E7-EC52-3ABB-B647-99DCEF2DAFE5`; tree khớp Release/DMG. Build 13 được sao lưu và quit bình thường khi không có tài liệu mở. DMG local và source GPL đúng commit đã có trong Downloads. [Biên nhận cài](bao-cao/bang-chung/ID-PHOTO-20261007/local-install-receipt.json).
- Chưa có cọ sửa mask, tự canh mắt hoặc làm đẹp da; cần kiểm tra tóc/kính/quần áo. `releaseReady=false`; 19/43 vẫn là nghiệm thu build 3 lịch sử. Máy đích/IME/full acceptance/hiệu năng/full quota/ký/cài sạch và qualification ảnh thẻ còn mở. Chưa push/CI remote/deploy website build 14.
- [Báo cáo](bao-cao/ANH_THE_2026-10-07.md), [bằng chứng](bao-cao/bang-chung/ID-PHOTO-20261007/README.md).

---

# Build và tự cài vào Applications — 07/10/2026 (build13, lịch sử)

**DONE local:** Theo ủy quyền mới, đã build Release và tự cài **PhotoAxis1.0.0(13)** tại `/Applications/PhotoAxis.app`, kiểm strictcodesign/câyfile/executable/Core khớp Release đã kiểm. App đã mở, process đúng đường dẫn, ba tab hợp nhất và cài đặt EN/cm hiện có giữ nguyên. Trước khi cài không có app tại đích hoặc phiên chạy; không bỏ tài liệu người dùng. [Receipt và bằng chứng](bao-cao/bang-chung/LOCAL-INSTALL-20261007/README.md).

Quy trình các lần sau: build/kiểm tra→tự cập nhật Applications→xác minh version/chữ ký/app chạy; bảo toàn tài liệu chưa lưu và giữ bản cũ phục hồi khi thay thế. Đã ghi nhớ theo yêu cầu trực tiếp; không cần yêu cầu người dùng tự kéo app sau mỗi chặng. Không thêm updater vào sản phẩm hoặc tự push/deploy. Ký ad-hoc local; nghiệm thu public/Gatekeeper/máy đích và mọi gate chưa đóng vẫn giữ nguyên.

---

# Hợp nhất bố cục — build 13, chốt 07/10/2026

**DONE triển khai và kiểm chứng local theo yêu cầu mới.** Bỏ “Tập trung/Đầy đủ”, giữ một workspace với ba tab **Thuộc tính · Lớp · Lịch sử**. Header gọn hơn30pt; thu gọn chung luôn có trên Chỉnh sửa/OCR/Bảng ảnh/Làm mờ–che. Cờ bố cục cũ không còn dùng, không reset cài đặt khác; theme Tối/Sáng/Theo hệ thống giữ nguyên.

- **24/24 ca liên quan PASS**; full258: **251 PASS/1 FAIL Telex đã biết/6 SKIP opt-in**. Release,18policy,675khóaVIEN/544refs/project/codesign PASS. Sáu benchmark không chạy lại; số đo P12 runtime build12 bên dưới là lịch sử, không chứng nhận hiệu năng build13.
- Native VI tối/EN sáng mở project schema5 hai lớp, đủ ba tab, thu gọn/mở lại giữ tab PASS theo phạm vi; VI chuyển bốn trang, Levels18/1,4/255, nhân bản→History→Undo trả Saved. ZIP/model/asset/project byte giữ nguyên. Chưa full native VIEN/IME/máy đích.
- Source **40e1fbc**, nhánh `codex/unified-workspace`; DMG local từ checkout sạch, mount/tree/codesign/GPL/source/detach/hash PASS. **DMG và source build13 đã có trong Downloads**. [Receipt](bao-cao/bang-chung/UNIFIED-WORKSPACE-20261006/delivery-receipt.json). App Applications không thay tự động; chưa push/CI remote/deploy.
- [Báo cáo](bao-cao/HOP_NHAT_BO_CUC_2026-10-07.md), [bằng chứng](bao-cao/bang-chung/UNIFIED-WORKSPACE-20261006/README.md), [hướng dẫn](HUONG_DAN_CONG_CU_CO_BAN.md). `releaseReady=false`, P12/R02 BLOCKED_EXTERNAL;19/43 thuộc build3 lịch sử. Các gate IME/thiết bị/hiệu năng/full acceptance/quota/ký/cài sạch giữ mở.

---

# P12 runtime — kiểm chứng bộ đo và lưu/xuất native, 06/10/2026

**DONE phần độc lập local; P12/R02 vẫn BLOCKED_EXTERNAL.** Sửa test có thể báo PASS khi 0 frame: chờ full-quality presented, đếm request unique, loại warmup/settle/duplicate, FAIL nếu thiếu frame/lượt. Floating chỉ dùng trong hosted benchmark opt-in, không đổi cửa sổ sản phẩm. Sửa `check.sh` giữ bundle locator khi FAIL và trả đúng exit code.

- Full Debug **258 ca:251 PASS/1 FAIL Telex đã biết/6 SKIP opt-in**; **3 hồi quy đo frame mới PASS**. Release benchmark **6/6 PASS**,18 release-tooling tests PASS (2 mới), Release/localization678 khóa–547refs/project/codesign PASS.
- Probe cuối148 mẫu/5 lượt pan mô phỏng24 MP/10 lớp: **51,50–55,55 FPS, p95 request→present39,41 ms** trên M1 Pro32 GiB/macOS 27/Xcode 27/Retina 2×. Lượt visible riêng trước đó144 mẫu/50,80–53,53 FPS/p9547,10 ms được giữ riêng. Không chứng nhận native physical-input/continuous FPS/máy đích, không nhận app tăng tốc từ việc đổi harness.
- Worker p95 pan12,03/zoom12,91/slider9,99/Perspective17,42 ms; stress40 MP/50layer/120 MP/5 tab/5 vòng PASS, cache decoded=0 khi đóng; Recovery 10,56 s. Cảnh báo Metal/QoS và memory dài hạn còn mở.
- Native VI: mở 10 lớp/pan/Escape/pasteText/SaveAs/WebJPEG/quit–reopen11 lớp/Saved PASS theo phạm vi. ZIP CRC/10 lớp cũ/byte nguồn/SHA/JPEG2048×1365/ICC+sRGB/144 PPI PASS; hash giữ nguyên sau reopen. Telex/VNI đã enabled nhưng active nguồn Việt trong editor chưa xác nhận; lượt phím vẫn ASCII. Không có physical-input latency trace và chưa rerun toàn bộ VI–EN/A39.
- Test/tooling commit **4da0a0b** trên `codex/p12-runtime`; production source **83bf7fb**, build 12, Release UUID/executable/Core SHA không đổi so bản đã giao. Không tạo DMG mới từ test-only, chưa push/CI/deploy ở chặng này.
- [Báo cáo](bao-cao/P12_RUNTIME_2026-10-06.md), [bằng chứng](bao-cao/bang-chung/P12-RUNTIME-20261006/README.md). `releaseReady=false`;19/43 là nghiệm thu build 3 lịch sử. Tiếp theo còn A22/IME/full native acceptance, máy chuẩn/macOS 14/non-Retina/FPS dài hạn, quota/dữ liệu thực và ký/notary/cài sạch.

---

# Công cụ cơ bản — build 12, 06/10/2026

**DONE triển khai và kiểm chứng local:** Tẩy Paint; Levels/histogram; Guides/căn canvas; sao chép/preset chỉnh ảnh; xuất nhanh; vùng chọn chữ nhật/elip. Bổ sung Eyedropper 1/3/5 px, 8 màu gần đây và bố cục Tập trung/Đầy đủ native. Giữ Tối/Sáng/Theo hệ thống. [Phạm vi đã duyệt](DAC_TA_CONG_CU_CO_BAN.md), [hướng dẫn](HUONG_DAN_CONG_CU_CO_BAN.md).

- Full suite **255 ca: 248 PASS / 1 FAIL Telex đã biết / 6 SKIP opt-in**; **14 ca mới PASS**. Sáu benchmark Release riêng PASS; Release cuối/678 khóa VI–EN/547 tham chiếu/project inventory/16 release-policy tests PASS.
- Native VI/EN Release cuối kiểm bố cục và mở .paxis schema 5; VI kiểm Levels/preset qua mở lại, Brush/Tẩy theo ROI, bỏ chọn, Undo/Redo, lưu và PNG gốc/in. Audit độc lập: nguồn giữ nguyên byte/ZIP CRC PASS; **0 pixel ngoài vùng chọn thay đổi**, tâm tẩy khôi phục đúng, PNG 640×480/300 PPI.
- Worker p95 10,36/10,16/9,00/17,26 ms cho pan/zoom/slider/Perspective. Probe native mô phỏng 64 mẫu, p95 55,70 ms, FPS dao động 3,83–37,78: chưa chứng nhận FPS liên tục/máy đích, không nhận mọi chỉ số cải thiện. Cảnh báo Metal/QoS còn.
- DMG local từ commit sạch **83bf7fb**, mount/tree/codesign/GPL/source/detach/hash PASS; app + source tương ứng đã giao cùng DMG. [Receipt](bao-cao/bang-chung/BASIC-TOOLS-20261006/delivery-receipt.json). Không thay app trong Applications; chưa push/CI remote/deploy website build 12.
- Tẩy chỉ Paint hiện/không khóa/chưa biến đổi/cùng canvas; histogram nguồn; căn một lớp; vùng chọn hiện hành không lưu/Undo riêng, clip nét có lưu. **`releaseReady=false`**; 19/43 thuộc build 3, các gate nghiệm thu/IME/máy đích/hiệu năng/quota/ký/cài sạch vẫn mở.
- [Báo cáo đầy đủ](bao-cao/CONG_CU_CO_BAN_2026-10-06.md), [bằng chứng](bao-cao/bang-chung/BASIC-TOOLS-20261006/README.md).

---

# Tối ưu hiệu năng — build 11, 05/10/2026

**DONE triển khai local cả ba nhóm H01–H13 đã được duyệt.** Queue ưu tiên input mới nhất; cache có giới hạn/source-preview/GPU texture; giảm refresh layer, cache Brush/Clone/Privacy/Bảng ảnh, OCR ROI; tách worker tương tác/tiện ích/background và bỏ băm lặp byte immutable đã kiểm. Nguồn/Undo/schema/chất lượng xuất giữ nguyên. Source triển khai `6807268`, nhánh `codex/performance-latency`.

- Bộ cuối **241 ca: 234 PASS / 1 FAIL Telex đã biết / 6 SKIP opt-in**; **11 ca hồi quy mới PASS**. Benchmark riêng **6/6 PASS**. Release, arm64, minOS 14, ký ad-hoc, 644 khóa VI/EN, 527 tham chiếu và danh mục project PASS. Chưa chạy CI remote build 11; CI build 10 giữ riêng.
- Cùng máy/fixture 24 MP, 10 layer, 5 lượt: worker p95 pan 35,30 → 10,73 ms; zoom 36,10 → 10,91 ms; slider 32,33 → 8,80 ms; góc phối cảnh 40,32 → 15,57 ms, giảm **61,4–72,8%**. Recovery 5 tab: 14,80 → 10,61 s. GPU completed texture 13,76 ms so với cached bitmap 16,58 ms, sai khác pixel ≤1/255. **Không nhận giảm RAM đỉnh**: RSS process benchmark 2.668,59 → 2.673,31 MiB. Lifecycle trong process riêng: pool GPU cuối 1.426,52 MiB, giảm từ lượt thử context riêng 2.552,27 MiB nhưng vẫn cao hơn baseline 1.231,34 MiB; RSS đỉnh 2.584,88 MiB so với 2.551,00 MiB trước tối ưu.
- Hai lượt native Release VI đã kiểm GPU/Fit/pan/Brush/Clone/Undo, bảo mật, bảng ảnh và OCR. Lượt đầu source `7b4b376` kiểm thêm Apply hai cover, Redo, lưu project và xuất PNG full. Lượt cuối source `6807268` mở lại project 5 layer, kiểm lại tương tác, xuất PDF/PNG bảng ảnh và TXT OCR đúng 3 dòng. Trace cuối có 27 mẫu tương tác: input → present p95 **87,48 ms** trên ảnh 24 MP/tối đa 5 layer. Probe native cuối có 148 frame/5 lượt pan mô phỏng, **50,84–54,13 FPS** trên 24 MP/10 layer; chưa chứng nhận FPS liên tục với chuột thật hoặc máy chuẩn. Audit nguồn byte/SHA/CRC, 1.491.140 pixel che đen đục, bitmap PNG/PDF A4 300 PPI và TXT UTF-8 PASS theo phạm vi báo cáo.
- [Báo cáo](bao-cao/HIEU_NANG_2026-10-05.md), [bằng chứng](bao-cao/bang-chung/PERFORMANCE-20261005/README.md), [biên nhận app/source GPL](bao-cao/bang-chung/PERFORMANCE-20261005/delivery-receipt.json). App giao riêng; chưa push/deploy hoặc tạo DMG mới.
- `releaseReady=false`; **19/43 là nghiệm thu build 3 lịch sử**. Các điều kiện macOS 14/non-Retina/M1 16 GB, IME, FPS, full acceptance, Metal/QoS, dữ liệu Scan thực, quota Paint/Privacy, OCR cold/warm, bảng ảnh 100 ảnh, nhận diện gương mặt và Developer ID/notary/cài sạch còn mở. Baseline 9 DONE / 7 BLOCKED_EXTERNAL / P16 khi cần giữ nguyên.

---

# Tiện ích tài liệu và bảo mật — build10, 05/10/2026

**Đã triển khai, đã kiểm thử local, còn giới hạn nghiệm thu native.** Theo yêu cầu mới, đã bỏ các chức năng điều tra khác khỏi giao diện và luồng vận hành; chỉ giữ **OCR tiếng Việt** và **Bảng ảnh**. Thêm **Làm mờ/che** trên ảnh đang mở. Bảng ảnh có thêm ảnh hiện tại hoặc nhiều tệp, đổi thứ tự, chú thích, xem trước A4 tự động, bố cục1/2/4/6ảnh, giấy dọc/ngang; xuất toàn bộ PDF hoặc trang hiện tại thành PNG300PPI. Bảo mật có che đen, làm mờ, khảm ô vuông, mức độ xem trực tiếp, tối đa20vùng và gợi ý gương mặt trên máy. Chốt thành lớp khóa, một lần hoàn tác. Dự án liên kết hồ sơ cũ mở thành bản sao; giữ nguyên hồ sơ và chặn ghi đè kể cả qua liên kết thư mục.

- Bộ kiểm thử cuối **227ca:223PASS/1FAILTelex đã biết/3SKIPbenchmark**; **17ca mớiPASS**. Release/kýad-hoc,644khóaVIEN/527thamchiếu, danh mục project,16kiểm thử đónggói và12trang websitePASS. CI macOS15.7.9/Xcode16.4 **222PASS/0FAIL/5SKIP**,227tổng,17ca mớiPASS; Debug/test/ReleasePASS. Không đổi FAILlocal thànhPASS. DMGlocal từ checkout sạchccef7e9 đãmount/tree/codesign/GPL/hash/detachPASS, khớpReleaseUUID/Core/executable. [Receipt](bao-cao/bang-chung/UTILITIES-PRIVACY-20261004/delivery-receipt.json). Website build10 đã triển khai;27fileHTTPS/hash/commitb9f5956PASS. Bản chỉnh chữ website/receipt cuối được deploy và lưu proof ngoàiGit cùngDMG.
- NativeVIRelease đã kiểm kéo2vùng, đổi chế độ, kéo mức độ, chốt, hoàn tác/thực hiện lại và lưu. Dự án có3lớp,2vùngche khóa, schema1 và nguồn nhúng đúng nguyên byte. Xuất qua bộ xử lý đọc chính dự án đã lưu từ giao diện, đối chiếu độc lập: **93.914pixel che đen đục / 930.086pixel ngoài vùng giữ nguyên**; PDFA4 có một bitmap2480×3508, không có chữ chọn/copy hay tệp đínhkèm. Máy khóa ở bước xuất native; **OCR/Bảngảnh/xuất/mở lạiEN trên giao diện build10 chưa đủ bằng chứng**, không ghiPASS thay thế.
- [Hướng dẫn](HUONG_DAN_OCR_BANG_ANH_BAO_MAT.md), [phạm vi](DAC_TA_TIEN_ICH_BAO_MAT.md), [báo cáo](bao-cao/TIEN_ICH_BAO_MAT_2026-10-05.md), [bằng chứng](bao-cao/bang-chung/UTILITIES-PRIVACY-20261004/README.md). Tài liệu Investigation1/2 bên dưới là lịch sử, không mô tả chức năng hiện hành.
- `releaseReady=false`; baseline9DONE/7BLOCKED_EXTERNAL/P16khi cần giữ nguyên.19/43là nghiệmthu build3. Các gate máyđích,IME,hiệu năng,Scan/Paint,nghiệmthu đầyđủ,ký/càiđặt và qualificationOCR/Sheet/Privacy chưa đóng.


---

# PhotoAxis — Tiến độ thực hiện

## Cài đặt và kiểm thử toàn ứng dụng — build9, 04/10/2026

**DONE triển khai local:** thiết kế lại Cài đặt native theo danh mục trái/nhóm nội dung phải với6nhóm; **Tối/Sáng/Theo hệ thống** áp dụng ngay/lưu qua mở lại. Thêm vòng cọ, recovery10/30/60giây, PNG/JPEG/quality/linkdefaults; reset riêng nhóm. Sửa màu surface/border cố định, hủyOCR/late results/oneworker và qualitysai không chặn lưu các tùy chọn khác.

- Fullsuite **210tổng:206PASS/1FAILTelex đã biết/3SKIPbenchmark**,9ca mớiPASS. Release/inventory/localization564khóa453refs/16policy/12websitepagesPASS. CI Xcode16.4/macOS15.7.9: **205PASS/0FAIL/5SKIP**,210tổng,9ca mớiPASS; Debug/test/ReleasePASS.
- Benchmark riêng3PASS:24MPopenmedian0,104s/PNGexport0,384s;5tabfullquota recovery14,69s/40MPexport1,463s. Perspectivecornerworkerchỉ23%≤33,333ms; PERF-03/máyđích/nativeFPS không đóng. Benchmark trước sửaSettings-onlyvalidation,provenanceUUID riêng.
- Releasecuối VIEN12categorycaptures/theme/relaunch/NaNquality→recovery30/nativeJPEG74linkoff/OCRApply→Cancel→Compare/reopenproject kiểm xong. AuditZIPschema4/twolayers/sourcebytes/CRC/JPEGsRGB72PPI/noGPSPASS. OCRcompletioncold chưa xác minh; minimumlayout chỉhosted, native940×660pt.
- [Báo cáo đầy đủ](bao-cao/CAI_DAT_KIEM_THU_2026-10-04.md), [Cài đặt](HUONG_DAN_CAI_DAT.md), [bằng chứng](bao-cao/bang-chung/PREFERENCES-QA-20261004/README.md), [CI](bao-cao/bang-chung/PREFERENCES-QA-20261004/ci-summary.json). DMG local source sạch`434af6b` mount/tree/codesign/GPL/detach/hashPASS, SHA256`5954347044c83397ea0183ed2cc9a058598668a9cad6acf3a48d1da1cc8bc5aa`; binary/Core/UUID khớp Release đã kiểm. [Receipt](bao-cao/bang-chung/PREFERENCES-QA-20261004/delivery-receipt.json). Pages build9 tại75d446e, **27resource anonymousHTTPS/TLS/hash/commitPASS**, [proof](bao-cao/bang-chung/PREFERENCES-QA-20261004/pages-https.json). DocsreceiptHEAD cuối được deploy/kiểm lại và giữproofngoàiGit; stable vẫn disabled.
- `releaseReady=false`;19/43thuộcbuild3lịch sử; IME/máyđích/performance/Metal-QoS/OCRcold/realdata/fullacceptance/DeveloperID/notary/cài sạch vẫn mở. Baseline9DONE/7BLOCKED_EXTERNAL/P16khi cần không đổi.

## Phân tích ảnh đang mở và con trỏ native — build8, 04/10/2026

**DONE triển khai local:** Phân tích/Đầu ra theo tab đang mở, snapshot committed canvas cho tab thường; lưu phân tích thành `.paxcase` ghi rõ nguồn dựng, giữ nguyên `.paxis`, History và nguồn. Con trỏ NSCursor theo tool/handle/Option/Space/drag, giữ vòng cọ. Đã sửa lỗi guard chặn đích hồ sơ mới; Save/Open native cuối PASS.

- Full suite cuối **201 tổng: 197 PASS / 1 FAIL Telex đã biết / 3 SKIP benchmark**; **10 ca mới PASS**. Release, inventory, 536khóaVIEN/435references,16policy/12websitepages PASS. GitHubCI macOS15.7.9/Xcode16.4 **196 PASS / 0 FAIL / 5 SKIP**,201tổng,10ca mớiPASS; Debug/test/ReleasePASS.
- Native VI/EN theo tab, hiệu chuẩn100mm→50mm, vùng che/PNG, Save analysis/verify/Open case, ordinary tab không fallback case, comparison/Crop corner drag→Cancel/tool selection đã kiểm đúng phạm vi. Audit10event/source/archive/model hashes PASS;147.917pixel che đen đục,876.083ngoài vùng bằng snapshot; `.paxis`/nguồn nhúng không đổi.
- **OCR cold native cuối chưa hoàn tất**, ghi trạng thái rồi quit QA/mở lại tài liệu đã lưu; case thử cuối không OCR event. Lượt ROI3dòng/xác nhận trước sửa guard giữ riêng, không nhận rerun cuối. Bitmap cursor/NSCursor.current/modifier/Space/tất cả handles kiểm hosted; CUA screenshot có con trỏ điều khiển riêng.
- DMG local build8 từ checkout sạch a4e44de, mount/tree/codesign/GPL/hash/detach/copyPASS, SHA256`a2525c73714e63629e075afd08dcc979b09b66a5d5fdd380be62f6875aaa2080`; binary/Core/UUID đúng bản kiểm. Website VI/EN build8,27fileHTTPS/hash/commitPASS. [Báo cáo](bao-cao/OPEN_IMAGE_CURSOR_2026-10-04.md), [hướng dẫn](HUONG_DAN_DIEU_TRA.md), [CI](bao-cao/bang-chung/OPEN-IMAGE-CURSOR-20261004/ci-summary.json), [receipt](bao-cao/bang-chung/OPEN-IMAGE-CURSOR-20261004/delivery-receipt.json).
- `releaseReady=false`; **19/43 thuộc build3 lịch sử**, không nâng gate IME/máy đích/hiệu năng/fullquota/OCRcold/dữ liệu thực/DeveloperID/notary/cài sạch. Baseline9DONE/7BLOCKED_EXTERNAL/P16khi cần không đổi.

## Thước, Cài đặt và công cụ hồ sơ dễ tìm — build7, 03/10/2026

**DONE local:** thiết kế lại thước28/48pt, số dọc nằm ngang và nhãn ở mép không bị cắt; tọa độ khớp canvas, đơn vịpx/mm/cm/in theoPPI. Cài đặt native bốn nhóm Chung/Workspace/Canvas/Cọ mặc định, lưu/validation/reset riêng, tùy chọn nền/ô trong suốt cập nhật trực tiếp; cọ mặc định cho tài liệu mở mới. Bốn nút Chỉnh sửa/Nguồn/Phân tích/Đầu ra luôn thấy trong sidebar, tiếp tục dùng controller/canvas/hồ sơ chung.

- Full suite cuối **191ca:187PASS/1FAILTelex đã biết/3SKIPbenchmark**; **7ca mới PASS**. Release/ad-hoc,527khóaVIEN/431references, inventory/16policy/12websitepages PASS. NativeVI/EN thước/Cài đặt/bốn trang, bảngEN260pt/cọ90px/khởi động lại đã kiểm. Hồ sơ tổng hợp14event và PNG1600×640:148200pixel che đen đục,875800pixel ngoài vùng bằng nguồn; byte/model/archive không đổi.
- Native resize Cài đặt bằng CUA chưa thành công; min680×560 kiểm hosted. Không nhận đã chạy lại OCR/video/đo native hoặc full A01–A43. `releaseReady=false`, **19/43 thuộc build3 lịch sử**; IME/máy đích/hiệu năng/full quota/DeveloperID/notary/cài sạch tiếp tục mở.
- [Báo cáo](bao-cao/WORKSPACE_UI_2026-10-03.md), [Cài đặt](HUONG_DAN_CAI_DAT.md), [hướng dẫn điều tra](HUONG_DAN_DIEU_TRA.md). DMGbuild7 source sạch8c39847 mount/tree/codesign/GPL/hashPASS, SHA256`c5cc4f08c9b9e09595686dc84700966e47be04d22e621209d3172849089905fd`. Pages27fileHTTPS/hash/commitPASS. GitHubCI macOS15.7.9/Xcode16.4: **186PASS/0FAIL/5SKIP**,191total,7ca mớiPASS,Debug/test/ReleasePASS. [CI](bao-cao/bang-chung/WORKSPACE-UI-20261003/ci-summary.json), [receipt](bao-cao/bang-chung/WORKSPACE-UI-20261003/delivery-receipt.json).


## Brush, Clone Stamp và preview tự động — build 6, 03/10/2026

**DONE local — Paint1:** Brush B và Clone Stamp S đã tích hợp vào thanh công cụ native và canvas chung. Cỡ/độ cứng/độ đậm liên tục; kéo hiện nét, thả chốt một Undo, Escape hủy. Clone lấy composite đã chốt bằng Option-click hoặc click + Option-Return, giữ mẫu cố định và hỗ trợ Aligned. Không thay byte ảnh tiếp nhận. Project có nét dùng schema4, đọc lại1–3; hồ sơ giữ mẫu clone dẫn xuất và kiểm SHA256/audit.

- Scan tự cập nhật khi kéo/nhập, bỏ nút Xem trước. Crop/Perspective có inset tự cập nhật; Image Size/Canvas Size có candidate trực tiếp. Apply/Return chỉ chốt Undo, Cancel phục hồi model/viewport. Lỗi dải đen ngoài vùng nét khi xoay Scan đã sửa và có hồi quy alpha.
- Full suite **184 ca: 180 PASS / 1 FAIL Telex đã biết / 3 SKIP benchmark**; **16 ca mới đều PASS**. Release/ad-hoc PASS; 486 khóa VI/EN/400 references, inventory/12 trang website/16 policy PASS. Native VI/EN lưu/mở schema4, vẽ/lấy mẫu, Undo/Redo và PNG1200×900; đối chiếu asset hash/original bytes/pixel màu độc lập PASS. Native Scan3°/Image Size/Perspective auto đã kiểm trong phạm vi ghi ở báo cáo.
- [Báo cáo](bao-cao/PAINT_LIVE_2026-10-03.md), [hướng dẫn](HUONG_DAN_BRUSH_CLONE.md), [đặc tả mở rộng](DAC_TA_PAINT.md). GitHubCI Xcode16.4/macOS15.7.9: **179PASS/0FAIL/5SKIP**,184total,16ca mớiPASS, Debug/test/ReleasePASS. Pages build6 hậu kiểm27fileHTTPS/hash/commitPASS. DMG source sạch7312eb1 mount/tree/codesign/GPL/hashPASS, SHA256`5caf36bf04225f134a176163d3b2ea4304f4b75a3ac95a932170ab4ddbe1b4a2`. [CI](bao-cao/bang-chung/PAINT-LIVE-20261003/ci-summary.json), [receipt](bao-cao/bang-chung/PAINT-LIVE-20261003/delivery-receipt.json).
- `releaseReady=false`; không nâng các gate IME/máy đích/hiệu năng/full quota/Developer ID/notary/cài sạch thành PASS. **19/43 là nghiệm thu build3 lịch sử**, chưa full A01–A43 build6. Pressure/tablet/eraser/healing/custom brush/masks và các tiện ích điều tra ngoài phạm vi hiện có chưa triển khai.


## Hợp nhất workspace — build 5, 03/10/2026

**DONE local:** đã bỏ menu/cửa sổ Điều tra riêng, hợp nhất vào bảng **Chỉnh sửa / Nguồn / Phân tích / Đầu ra** của workspace PhotoAxis. Tham số nằm trong bảng bên phải; OCR/đo/vùng che/chú thích chọn trực tiếp trên canvas. Đối chiếu và rà soát hiển thị ngay trong cửa sổ chính. Tệp → Mở nhận `.paxcase`; danh mục và hồ sơ đồng bộ với tab. Draft đổi tab/model được hủy; không thay mất tab orphan chưa lưu; nguồn và durable audit giữ nguyên.

- Full suite cuối **168 ca: 164 PASS / 1 FAIL Telex đã biết / 3 SKIP benchmark**; **9 ca mới PASS**. Release/ad-hoc PASS, UUID **E9797D10-3807-344C-AE33-A172F11B04A5**. 466 khóa VI/EN/392 references, inventory/12 trang website/16 policy PASS; không còn constraint xung đột trong log cuối.
- Native binary cuối VI/EN: mở case/ảnh, kéo ROI OCR34,33,1489,420→đúng3dòng→xác nhận giữ bản máy; đo100mm→50mm; swipe/zoom chung; chọn vùng che→PNG148.200pixel đen đục. Đối chiếu độc lập19event/source/archive/output hashes PASS. OCR cold vẫn chờ đáng kể, chưa đóng qualification.
- [Báo cáo đầy đủ](bao-cao/HOP_NHAT_WORKSPACE_2026-10-03.md), [provenance](bao-cao/bang-chung/WORKSPACE-20261003/build-manifest.json), [hướng dẫn](HUONG_DAN_DIEU_TRA.md). Website VI/EN đã triển khai build5; hậu kiểm27file HTTPS/hash/commit PASS. GitHubCI Xcode16.4/macOS15.7.9: **163PASS/0FAIL/5SKIP**, Debug/test/ReleasePASS. DMGlocal từ source sạch9333cff đãmount/tree/codesign/GPL/hashPASS, SHA256 `32a7fad3139708906dcd445c76af6e18f092f8f0b201eb98cdf1ee31d1230802`. [CI](bao-cao/bang-chung/WORKSPACE-20261003/ci-summary.json), [receipt](bao-cao/bang-chung/WORKSPACE-20261003/delivery-receipt.json).
- `releaseReady=false`. Source/website public đã được duyệt; stable installer còn thiếu nghiệm thu IME/native/máy đích/quota/hiệu năng/ảnh-video-đo thực và DeveloperID/notary/cài sạch. **19/43 là acceptance build3 lịch sử, không nhận là full build5.** Trạng thái9DONE/7BLOCKED_EXTERNAL/P16khi cần của baseline chưa đổi. Các tiện ích timeline/batchOCR/search/PDFbảngOCR/nắn sách3D chưa triển khai.


## Scan1 — build4, 03/10/2026

**Đã bổ sung cả bốn nhóm chức năng bản scan theo yêu cầu, S01–S09 DONE local.** Phát hiện góc trang/căn chữ; làm trắng nền/giảm bóng–ám màu/nhiễu/làm rõ chữ/đen trắng thích nghi; nắn cong hai trục thủ công; chuẩn hóa A4/Letter/custom/PPI và batch1–50ảnh. Preview trước/sau/Apply một Undo/Cancel, metadata editable và source giữ nguyên; Scan schema3, đọc lại1/2; audit hồ sơ làm review/chuẩn đo cũ stale khi model đổi.

- Fullsuite mã cuối **155PASS/1FAILTelex/3SKIP**,159total;11caScan mới đềuPASS. NativeVI/EN và batchEN2trang đổi thứ tự→PNG/project/PDF/manifest→byte/hash/schema độc lậpPASS. Release/ad-hocPASS,16policyPASS,452khóaVI/EN/381referencesPASS,12websitepagesPASS.
- Fixture đường cong biết trước: độ trải baseline60px→0px. Đây là oracle nhỏ cho mô hình bow, không phải nghiệm thu mọi trang sách thực. Nắn sách3D tự động/PDF–TIFFimport/batchOCR chưa triển khai. Datasetcamera/sách/chữký/nétmảnh,50trangfullquota/macOS14/M1-16GB/performance chưa qualification.
- GitHubCI Xcode16.4/macOS15.7.9: **154PASS/0FAIL/5SKIP**, Debug/test/ReleasePASS. DMGbuild4 source sạchd8cb1d0 đượcmount/tree/codesign/GPL/hashPASS; SHA256 `0079c4b29cffa37cf68446f8df59cb01fb4a2fd00021bf1d5115eb8f053a05f8`. [CI](bao-cao/bang-chung/SCAN-20261003/ci-summary.json), [receipt](bao-cao/bang-chung/SCAN-20261003/delivery-receipt.json).
- Source/website public tiếp tục cùng GPLv3repo; DMGbuild4local và receipts được giao riêng. `releaseReady=false`, nút tải stable vẫn tắt. 19/43nghiệm thu baseline là phạm vi build3 lịch sử; chưa nhận đủ nghiệm thu build4.

[Đặc tả](DAC_TA_SCAN.md), [hướng dẫn](HUONG_DAN_SCAN.md), [báo cáo kết quả](bao-cao/SCAN_2026-10-03.md), [manifest cuối](bao-cao/bang-chung/SCAN-20261003/build-manifest.json), [readiness](READINESS_PUBLIC.json).


## Website, mã nguồn GitHub và DMG — 03/10/2026

**Đã hoàn thành yêu cầu website GitHub Pages, công khai source và xuất DMG local.** [Một repo ứng dụng/website](https://github.com/nguyenduchai/PhotoAxis), [website Việt/Anh](https://nguyenduchai.github.io/PhotoAxis/), giấy phép **GPL-3.0-only**, hỗ trợ GitHub Issues. 12 trang đã cập nhật hướng dẫn tự build, Privacy GitHub và ảnh OCR/đo build 3; 27 file HTTPS/hash/manifest cùng browser desktop/mobile VI/EN PASS.

- DMG build 3 từ source sạch 43a5b93, binary UUID741E1DF7, SHA256 `447f1b3649d29518edbe4c1eae53acd7300ef8a4dd03bca8c1558bb93b6e94db`; mount/tree/codesign/hash/LICENSE/SOURCE/detach và bản sao giao PASS. Có sửa callback Undo đồng bộ để tương thích Xcode16.4.
- CI GitHub Xcode16.4/macOS15.7.9: **143 PASS/0 FAIL/5 SKIP**, Debug/test và Release PASS. SKIP benchmark/IME/màn hình lớn không đóng các nghiệm thu này. Local full suite **144 PASS/1 FAIL Telex/3 SKIP**; HDR/layout riêng **2 PASS/0 FAIL/0 SKIP**. 16 policy tests, inventory và 404 khóa VI/EN PASS.
- Source/website đã public; **bộ cài stable public vẫn chưa đủ**: 19/43 ca nghiệm thu PASS, thiếu Developer ID/notary/cài sạch và các qualification đang ghi. `releaseReady=false`, installer download disabled. Snapshot source public loại ảnh Adobe nội bộ; lịch sử cũ giữ local.

[Báo cáo và các bằng chứng](bao-cao/GITHUB_PAGES_DMG_2026-10-03.md), [receipt DMG](bao-cao/bang-chung/GITHUB-PAGES-20261003/delivery-receipt.json), [CI](bao-cao/bang-chung/GITHUB-PAGES-20261003/ci-final-summary.json), [readiness](READINESS_PUBLIC.json).

Workflow Pages có job hậu kiểm HTTPS/hash/commit sau mỗi deploy, lưu receipt `pages-https-proof` 30 ngày; bản receipt bàn giao được giữ cùng DMG. Kiểm trên runner GitHub độc lập với AdGuard đang chèn script vào HTML nhận tại máy. [Workflow và kết quả mới nhất](https://github.com/nguyenduchai/PhotoAxis/actions/workflows/pages.yml).

## Nghiệm thu native trước công khai — build 3, 03/10/2026

**Đã chốt thêm A04/A07/A26 qua native Tiếng Việt và English; tổng 19/43 PASS, 24 ca chưa đóng.** Tạo/lưu đủ4preset và custom, validation/nền/PPI,5tab/giới hạn thứ6, phiên chữ/Undo riêng từng tab, History branch và Saved marker đều đã kiểm. Audit độc lập ZIP/model/preview/AX/samples PASS, nguồn sản phẩm/binary không đổi. [Báo cáo](bao-cao/P12-native2.md), [bằng chứng](bao-cao/bang-chung/P12-native2/manifest.json).

- Benchmark build3 mới **3PASS/0FAIL/0SKIP** trên root riêng: Open24MP median97,12ms; PNG24MP356,01ms; recovery5tab14,746s; cache0 sau5vòng full quota. Perspective corner chỉ31% mẫu worker≤33,333ms, cần đánh giá PERF-03; chưa nativeFPS/máyM1-16GB. [Số đo mới/lịch sử](BENCHMARK_P12.md).
- A22 có tiến bộ từng phần: phím ASCII trên UI VI thực thành “tiếng việt\nthử nghiệm”, Return/CmdReturn/Save/Escape và file đúng. EN chưa xác minh nguồn nhập, VNI chưa kiểm; **P06/A22 vẫn BLOCKED_EXTERNAL**. Không thay chứng minh composition cụ thể bằng Unicode paste/marked-text test.
- Full suite144PASS/0FAIL/4SKIP là lượt Investigation2 của cùng code, không nhận đã rerun chặng này. Release/QA VI–EN/Core/fingerprint/codesign đối chiếu lại PASS. App1.0.0(3), source0169bf5/checkout3cfa00b trước báo cáo; chưa sửa mã sản phẩm.

**Chưa đủ public.** P00–P16 vẫn9DONE/7BLOCKED_EXTERNAL/P16khi cần; Investigation1I01–I10 và Investigation2I11–I14 DONE local; R01–R12 chưa gatePASS đầy đủ. Còn IME/native tổng thể/macOS14/non-Retina/M1-16GB/performance/Metal-QoS/quota điều tra, dữ liệu ảnh/video/đo thực, DeveloperID/notary/cài sạch và publisher/support/license/giá/target. [Readiness](READINESS_PUBLIC.json), [known issues](KNOWN_ISSUES.md). Bước tiếp: hoàn tất nguồn nhập/IME để chốtP06, tiếp tục phần native độc lập và qualificationP12; chuỗiP13→P15 khi đủ danh tính/target/gates.

## Bàn giao Investigation 2 — 02/10/2026 (lịch sử)

**Đã triển khai cả ba nhóm mở rộng OCR tiếng Việt, video và đo có hiệu chuẩn; I11–I14 DONE local.** Bản **PhotoAxis1.0.0(3)** gồm I01–I14, native/offline; source `0169bf52cd0d3793c0027a82888833c8a58f4f78`, full suite **144PASS/0FAIL/4SKIP**, Release/ad-hoc và DMG local PASS,16policytestsPASS,404khóaVI/EN/333tham chiếuPASS. [Báo cáo mở rộng](bao-cao/MO_RONG_DIEU_TRA.md), [tổng tiến độ/public](bao-cao/TONG_TIEN_DO_VA_PUBLIC_2026-10-02.md), [hướng dẫn](HUONG_DAN_DIEU_TRA.md), [provenance](bao-cao/bang-chung/INVESTIGATION2/build-manifest.json).

- OCR sourceROI/bản máy read-only, revision xác nhận riêng, hash/engine/OS/log; fixture nhận đúng3dòng ngoài ROI không nhận. Native VI và EN mở/xác nhận/verify trên binary cuối.
- Raw video giữ đúng byte; actual decoded ordinal/PTS rational/track/transform/videohash; frame2 PTS0,350s và offset5giây giữ riêng, frame1 PTS0,100s. FramePNG SDR8bit riêng, không suy từ nominalFPS hoặc hứa pixel decode nguyên video.
- Calibration thước/đơn vị/căn cứ/modelhash; distance50cm và area100cm² trên fixture, stale guard và fault rollback. JSON phân tích snapshot riêng/unredacted với output receipt/hash. Case schema1 vẫn đọc, thêm analysis chuyển schema2; `.paxis` thường1/working2 giữ nguyên.
- Đối chiếu độc lập20event/hash/state,3ảnh/archive,1video,2OCR/2frame/3measure; output trước English confirmation cuối. Ảnh/AX native final UUID **4EFA7887-E96F-3149-B6F5-68BE3475F219** ở [INVESTIGATION2](bao-cao/bang-chung/INVESTIGATION2/native-qa.txt).
- DMG build3 local đúng source sạch, mount/tree/codesign/detachPASS, SHA `797ee11a3267d0fde0a90d003a97379fca3ffa442ece1a6d0c75f50aea8a84bc`; artifact ngoàiGit `$BUILD_ROOT/P13-local-_pehi_4j`. Chưa DeveloperID/notary/Gatekeeper/cài sạch. [Manifest](RELEASE_MANIFEST.md).

**Chưa đủ public.** BảngP00–P16 vẫn9DONE/7BLOCKED_EXTERNAL/P16khi cần; A01–A43 vẫn16PASS/27chưa đóng, R01–R12 chưa gatePASS đầy đủ. Chưa nghiệm thu Telex/VNI/native tổng thể/macOS14/non-Retina/M1-16GB/hiệu năng/quota/Metal-QoS; gói mới cần kiểm VIavailability/cold-warm/video camera/codec/điều kiện đo thực. Gallery website D54/build1 giữ vai trò lịch sử, hướng dẫn/privacy/release notes đã cập nhật nội dung mới. [Known issues](KNOWN_ISSUES.md), [readiness](READINESS_PUBLIC.json), `releaseReady=false`.

Bước tiếp theo: đóng P06/A22 và nghiệm thu native độc lập, bố trí máy đích/dữ liệu được phép dùng/đo full quota để chốt P12; có DeveloperID/Team/namespace/notary và target/publisher/support/terms mới hoàn tất P13→P14→P15. Chữ ký số hồ sơ/timestamp bên ngoài/mã hóa/kho tập trung và các tiện ích timeline/batchOCR/clickpoints/PDFbảngOCR còn ngoài phạm vi hiện có; không tự nâng thành gate baseline mới.

## Bàn giao Investigation 1 — build2 (lịch sử)

**Gói phục vụ điều tra đã triển khai và kiểm chứng local I01–I10 (DONE).** PhotoAxis **1.0.0 (2)**, code `826bebf61c068ca1864fdf8a20f6b410ca13aa2f`; full suite **130 PASS/0 FAIL/4 SKIP**, Release/codesign local PASS, 16policytests PASS, 367khóa vi/en. Native VI/EN mở hồ sơ/Save/verify/zoom/pan/swipe/PNG/PDF/log đã chạy; đối chiếu35event và source/archive/output hashes, PNG2.035pixel vùng che đen đục, PDF raster A4 đã xem từng trang. [Báo cáo đầy đủ](bao-cao/GOI_DIEU_TRA.md), [hướng dẫn thao tác](HUONG_DAN_DIEU_TRA.md), [đặc tả riêng](DAC_TA_GOI_DIEU_TRA.md), [provenance](bao-cao/bang-chung/INVESTIGATION/build-manifest.json).

- Giữ file tiếp nhận đúng byte và metadata riêng trong `.paxcase`; working `.paxis` schema2, bản thông thường schema1; intake/ID/hash và nhật ký bền vững độc lập Undo. Archive tiếp nhận chuẩn hóa được giữ để phục hồi Delete → Save → Undo.
- Danh mục hồ sơ, mũi tên/ellipse/số/chữ/ô phóng to, so sánh nguồn/kết quả đồng bộ và metadata raw phân biệt thông tin do người dùng bổ sung.
- Bản ảnh PDF A4 1/2/4ảnh/trang, danh mục nguồn/full log JSON; review regions gắn model hash, PNG/PDF flatten có vùng che riêng và receipt. Save/lỗi ghi log/Cancel hai tab kiểm bằng test; output ghi worker.

Xcode27 first-launch setup đã hoàn tất và suite mới thực sự PASS trên macOS27.0.1. Bằng chứng assessment exit69 trước đó giữ làm lịch sử. Release hiện hành UUID **12159300-9A9E-32E9-8A06-08297E444A0B**. DMG D54/website gallery build1 là artifact lịch sử, không có Investigation 1. Candidate/readiness build2 đã cập nhật, **chưa đủ public**. A01–A43/R01–R12 không tự được đóng từ I01–I10; bảng P00–P15 dưới đây vẫn giữ trạng thái đã nghiệm thu trước đó.

Bước tiếp theo: thử quy trình với bộ ảnh được phép dùng, đo quota/thiết bị hỗ trợ và tiếp tục đóng nghiệm thu native/IME/Metal-QoS/máy đích; chuẩn bị ký/public khi có danh tính và target. OCR/video/đo có hiệu chuẩn chưa triển khai, thuộc phần mở rộng sau. [Known issues](KNOWN_ISSUES.md), [readiness hiện tại](READINESS_PUBLIC.json). Không suy hash thành bằng chứng nguồn gốc/thời gian hoặc chuỗi bảo quản đầy đủ.

## Quyết định đã xác nhận

- Đặc tả 1.0-draft.3 đã được người dùng chốt.
- Tên PhotoAxis; UI Tiếng Việt/English; `.paxis` một file ZIP.
- Phân phối trực tiếp từ website/GitHub Releases, ngoài Mac App Store.
- **Đánh giá sẵn sàng public trước gói điều tra — 02/10/2026 (lịch sử):** [báo cáo chi tiết từng chặng](bao-cao/DANH_GIA_SAN_SANG_PUBLIC_2026-10-02.md). 9 chặng DONE, 7 BLOCKED_EXTERNAL; A01–A43 có 16 PASS/27 chưa đủ bằng chứng, R01–R12 chưa gate nào đạt đầy đủ. Chưa đủ điều kiện public; phần còn thiếu gồm nghiệm thu native/IME/máy đích/hiệu năng và chuỗi ký–phân phối–vận hành. Kiểm lại inventory/localization/website/15 policy tests và 111 checksum PASS. Rerun `check.sh` trên macOS27.0.1 dừng trước test ở `xcodebuild -checkFirstLaunchStatus` exit69; license check exit0. Giữ 113 PASS trước đó đúng phạm vi macOS27.0, không nhận lượt mới đã PASS. Bằng chứng [READINESS-20261002](bao-cao/bang-chung/READINESS-20261002/assessment-checks.json).
- **P00–P05, P07–P09 DONE; P10/P11 triển khai và test local xong.** Save/Open `.paxis`, PNG/JPEG/ICC/atomic Export và committed recovery đã có. Bản sửa tiến độ **787e3d1 chạy 113 PASS/0 FAIL/4 SKIP**, Release PASS; benchmark renderer riêng trước đó 3 PASS. [P15-native](bao-cao/P15-native.md)/[ma trận](MA_TRAN_NGHIEM_THU.md) là bằng chứng baseline build1: native crop VI/EN, Save/Open/edit/Export/cancel/Recovery/quit hai tab đã có; còn native tổng thể/IME/macOS14/non-Retina/máy chuẩn, chưa đủ R02. Export/Recovery không còn là chức năng “chưa xây”.

## Ảnh chụp trạng thái khi soạn prompt

Repo có tài liệu và Git trên nhánh `main`, chưa có commit và chưa cấu hình remote tại lần kiểm tra này. Đây là dữ liệu ngày 20/09/2026, phải kiểm tra lại khi thực hiện P00. Mockup hiện có là mô phỏng tiếng Anh; chưa thay thế app native hoặc kiểm tra vi/en.

## Các chặng

| Chặng | Nội dung | Trạng thái | Bằng chứng/commit |
| --- | --- | --- | --- |
| P00 | Nền dự án, build, mô hình kiến trúc, dữ liệu thử | DONE | [Báo cáo P00](bao-cao/P00.md): Debug/test 6 PASS, Release build và mở native vi/en, manifest/log/ảnh; commit chứa báo cáo |
| P01 | Workspace native và khung Việt/Anh | DONE | [Báo cáo P01](bao-cao/P01.md): 13 test PASS, 6 ảnh/đo layout native, Release vi/en, persistence/reset; commit chứa báo cáo |
| P02 | Tài liệu, nhập ảnh, canvas, tab, zoom/pan | DONE | [Báo cáo P02](bao-cao/P02.md): 27 test PASS, native nhập/5 tab/zoom/pan/Place/alpha/close, Release và manifest; commit chứa báo cáo |
| P03 | Layer, command/undo, Move/Transform | DONE | [Báo cáo P03](bao-cao/P03.md): 38 test PASS, Release PASS, native Layers/Transform/History/Undo/Redo Việt–Anh; đã sửa overlay vượt viewport |
| P04 | Crop thường và hình học canvas | DONE | [Báo cáo P04](bao-cao/P04.md): 47 test PASS, Release PASS, native Crop/size/rotate/flip Việt–Anh; pixel/clip/source giữ nguyên |
| P05 | Perspective Crop trên ảnh đơn | DONE | [Báo cáo P05](bao-cao/P05.md): 60 test PASS, Release/chữ ký PASS; native quad/Preview/Apply/Undo/Redo vi/en; giữ nguồn/clip, xử lý pole ngoài vùng giữ |
| P06 | Type, Shape, Color | BLOCKED_EXTERNAL | [Báo cáo P06](bao-cao/P06.md): đã triển khai, 69 PASS/0 FAIL/1 IME SKIP; Release/native vi-en PASS phạm vi đã ghi; còn Telex/VNI thực tế A22 |
| P07 | Perspective Crop nhiều layer và chỉnh tiếp | DONE | [Báo cáo P07](bao-cao/P07.md): A18/A19/A21 PASS; 77 PASS/0 FAIL/1 IME SKIP; Release/chữ ký PASS; native VI và hosted VI/EN; P15-native bổ sung pointer EN bản D54; QoS còn theo dõi |
| P08 | Điều chỉnh ảnh | DONE | [Báo cáo P08](bao-cao/P08.md): phần điều chỉnh A25 PASS; 84 PASS/0 FAIL/1 IME SKIP tại mốc P08; Release/native/AX/alpha/Undo; Save/reopen A25 đã được P09 kiểm PASS |
| P09 | Định dạng `.paxis`, Save/Open an toàn | DONE | [P09](bao-cao/P09.md): schema/ZIP bounded, atomic Save/native Finder/VI↔EN; 94 PASS/0 FAIL/1 IME SKIP; A25/A27/A28 |
| P10 | Export PNG/JPEG và màu | BLOCKED_EXTERNAL | [P10](bao-cao/P10.md): implementation/P15-native PNG/JPEG/ICC/cancel40MP PASS; A20/A31/A32/A43 đạt phạm vi host, A33 camera/macOS14 còn thiếu |
| P11 | Recovery, vòng đời tài liệu, hoàn thiện ngôn ngữ/focus | BLOCKED_EXTERNAL | [P11](bao-cao/P11.md): P15-native startup VI/EN/SaveAs/quit2tab/Cancel/DontSave/restart PASS; IME/native tổng thể còn thiếu |
| P12 | Nghiệm thu A01–A43, hiệu năng, Release Candidate | BLOCKED_EXTERNAL | [P12-native2](bao-cao/P12-native2.md): build3 native A04/A07/A26 vi/en,19/43PASS; benchmark mới3PASS;144suitePASS cùng code ở lượt trước; native tổng thể/IME/thiết bị/performance còn thiếu |
| P13 | Ký, notarization, DMG, kiểm tra phân phối | BLOCKED_EXTERNAL | [P13](bao-cao/P13.md): icon/config/script/8policyPASS/localDMGverified; thiếu DeveloperID/R02/notary/clean install |
| P14 | Trang giới thiệu/tải, hướng dẫn, hồ sơ public | BLOCKED_EXTERNAL | [P14](bao-cao/P14.md):GitHub Pages public12trang VI/EN/desktop-mobile/27HTTPS-hash/sourceGPLv3/Issues PASS; gallery D54build1 và4EFAbuild3 cóprovenance; bộcàisigned/acceptance còn chờ |
| P15 | Public và kiểm tra đường tải thực | BLOCKED_EXTERNAL | [P15](bao-cao/P15.md):Source/websiteGitHub public vàPagesHTTPS đãkiểmPASS theo yêu cầu03/10;16policyPASS; bộcàisigned/cleaninstall/tag vẫnchưađủgates |
| P16 | Bảo trì/bản vá sau public | KHI CẦN | Không phải điều kiện chặn 1.0.0 |

## Bàn giao baseline build1 trước gói điều tra (lịch sử)

- **Đã bổ sung kiểm tra native thực và sửa lỗi UI — 02/10/2026.** Code commit `787e3d1`: giữ tiến độ Save/Export khi refresh/đổi tab/zoom. Full suite **113 PASS/0 FAIL/4 SKIP**, Release PASS; 4 SKIP gồm IME và benchmark opt-in. Benchmark riêng 3 PASS trước đó vẫn đúng phạm vi renderer không đổi; 15 policy tests của công cụ phân phối/public. [P15-native](bao-cao/P15-native.md) ghi source/UUID/hash và lỗi fixture QA đã sửa bằng ditto.
- **Các ca đã chốt thêm theo phạm vi máy đã thử:** A20/A23/A29/A30/A31/A32/A43. Native D54: pointer phối cảnh VI/EN; Save As/Open/sửa chữ hai dòng và shape; PNG/JPEG/ICC/PPI; Cancel encode40MP giữ byte đích/0 temp; timer/startup Recovery VI/EN/SaveAs; quit hai tab Cancel giữ dữ liệu, DontSave dọn records và restart không hồi sinh. Model/nguồn nhúng và PNG RGBA VI/EN giống nhau. Không nhận Unicode AX/paste là Telex/VNI.
- **P12–P15 có implementation và đầu ra local; toàn chặng vẫn BLOCKED_EXTERNAL.** Native shortcut/layout/reference/background-close tổng thể, bộ gõ thật, macOS14/non-Retina/M1-16GB/native present latency và đánh giá Metal/QoS còn thiếu. CUA kéo cạnh/góc không tìm được window, chưa kiểm resize tối thiểu; lần rà thêm History/shortcut sau đóng gói bị desktop khóa lại; không gọi đây là lỗi app. [Known issues](KNOWN_ISSUES.md), [readiness](READINESS_PUBLIC.json), `releaseReady=false`.
- **Website đã cập nhật ảnh native cuối VI/EN**, gồm Perspective trước/sau và startup Recovery đúng D54. Kiểm lại static/ảnh/layout CSS1280/390; site ZIP/manifest tách app. Preview localhost8642. Publisher/support/license/giá/target HTTPS/quyền chưa chốt; nút tải vẫn disabled, chưa deploy.
- **P13/P15 chưa signed/public:** có icon/DMG D54 mới được mount/đối chiếu payload và hash đúng bản test (checkout sạch 2a28b93, SHA `dc75214a…aaf9e2e`), archive P13 là lịch sử, và scripts fail-fast; cần Developer ID Application/Team/namespace/notary profile, target GitHub/source visibility/website/quyền và nghiệm thu R02/cài sạch. Không remote/push/tag/public; không dùng checksum local làm checksum bộ cài public. [Release manifest](RELEASE_MANIFEST.md), [P13](bao-cao/P13.md), [P15](bao-cao/P15.md).

## Bàn giao trước lượt native bổ sung (lịch sử)

- **P11 implementation/test hoàn tất; BLOCKED_EXTERNAL native/IME.** 109 PASS/0 FAIL/1 IME SKIP; timer ~10 giây, process QA `_exit(86)`/store mới phục hồi đúng, Cancel nhiều tab giữ records, Save đúng state/Discard chống resurrection. [P11](bao-cao/P11.md). P12 tiếp tục đo 24MP/10 layer và toàn quota.

- **P10 implementation/test đã xong; BLOCKED_EXTERNAL lượt native do máy khóa.** 102 PASS/0 FAIL/1 IME SKIP; PNG/JPEG actual ICC, alpha/matte/resize/PPI/GPS, HDR Save/Open và atomic Export. [P10](bao-cao/P10.md). Tiếp tục P11–P15 độc lập; không biến phần chờ desktop/macOS14 thành PASS.

- **P09 DONE — 02/10/2026.** `.paxis` ZIP32, schema 1 `photoaxis.document`; immutable sources/SHA-256, typed text/shape/image, Double matrix/clip và params. Safe Save/Save As có snapshot/saved state, native overwrite/cancel, Finder open; 94 PASS/0 FAIL/1 IME SKIP. A25/A27/A28 đạt, A20/A43 còn Export. [Báo cáo P09](bao-cao/P09.md), [format](DINH_DANG_PAXIS.md), [manifest](bao-cao/bang-chung/P09/build-manifest.json).
- **Tiếp tục P10–P15 theo yêu cầu làm toàn bộ ngày 01/10/2026.** Export → recovery/lifecycle/languages → acceptance/benchmark → signing/package → website/docs → public/postcheck. P16 chỉ khi có issue sau public. Không khởi động lại P00.
- P06 A22 vẫn BLOCKED_EXTERNAL do chưa có Telex/VNI thực. P12 đã chạy full-quota/worker benchmark; pointer English đã bổ sung native D54. macOS14/non-Retina/máy chuẩn/native present và QoS/MDB_MAP_FULL còn cần đánh giá. P11 xử lý Open/Close wording cũ. Không đổi các mục này thành PASS từ một build/test xanh.
- Máy có Apple Development nhưng **chưa có Developer ID Application**, chưa remote GitHub/website, chưa chốt chủ thể/support/license/giá hoặc notary profile. Đã hỏi thông tin cần thiết và đang làm các phần local độc lập; P13/P15 không giả ký/notarize/public.
- App 1.0.0 (1), baseline 1.0-draft.3; M1 Pro/32 GiB, macOS27/Xcode27, arm64/minOS14. Ký ad-hoc local, không push/public. Bundle/results ngoài repository tại `~/Library/Developer/PhotoAxisBuilds/83990cd22abb`.

## Bàn giao P08 (lịch sử)

- **P08 DONE — 01/10/2026.** Exposure −4…+4 EV; Brightness/Contrast/Saturation −100…+100%, neutral 0. Nhóm Image Adjustments thuộc từng layer image; chỉ chọn ảnh chưa khóa mới sửa. Thứ tự filter trước geometry/composite, neutral/bypass giữ byte RGBA, Saturation −100 xám; không thay nguồn hoặc màu layer khác. Duplicate giữ tham số và chia sẻ source. Contract dữ liệu đã bàn giao P09.
- Properties native có slider/ô số EV/%/Enable/Reset và cuộn. Preview riêng, một drag một Undo; Return chốt số, Cancel/Escape phục hồi đúng; Reset đồng thời bật nhóm. Sửa gesture dừng ở điểm bắt đầu, refresh ghi đè số khi mở session, numeric mất focus trước Cancel và action AX/keyboard. Có hồi quy opacity slider và generation thumbnail khi Undo/đổi tab.
- **84 PASS (33 Core + 51 AppKit), 0 FAIL, 1 IME SKIP, 1 runtime warning QoS cũ P07.** P08 thêm 7 test (2 Core, 5 AppKit); hosted VI/EN kiểm 12 tick/one Undo, numeric/validation/focus/lock và opacity. Pixel kiểm 1.102 mẫu alpha, 87 mẫu alpha một phần, dung sai 1/255; neutral/bypass so byte; oracle linear-sRGB độc lập và layer khác sau Perspective không đổi.
- Đo ngắn 20 render 640×480: median **3,32 ms**, max **4,75 ms**; không tăng decode nguồn qua tick nóng; cache 2.457.600 byte → 0 sau release. 60 preview liên tục/chuyển tab bỏ frame cũ. Chưa thay benchmark toàn quota/RSS/GPU P12.
- Release/chữ ký ad-hoc PASS, **268 khóa vi/en/255 tham chiếu**. Native VI kéo Exposure trên binary trước sửa action AX; final hosted VI/EN PASS. Release EN binary cuối đã chạy AX action/drag/numeric/validation/Cancel/Enable/Reset/Undo/Redo/gray/lock. Nhật ký và manifest ghi riêng UUID từng binary, không gán ảnh cũ cho bản cuối.
- **P06 vẫn BLOCKED_EXTERNAL ở A22.** Ca IME skip do context không có nguồn Telex/VNI thực. Chưa nhận kết quả kiểm tra tay bộ gõ/macOS/Return/Cmd+Return/Escape/composition; Unicode paste/marked-text không thay nghiệm thu này. Commit P06 `494b24e`, P07 `0eeba37`; các bằng chứng cũ giữ nguyên. P07 pointer English mixed-layer và warning QoS tiếp tục theo dõi P12; lượt native P08 không đóng các mục đó.
- Bằng chứng mới: [P08](bao-cao/P08.md), [manifest](bao-cao/bang-chung/P08/build-manifest.json), [summary](bao-cao/bang-chung/P08/test-summary.json), [native QA](bao-cao/bang-chung/P08/native-qa.txt), [số đo](bao-cao/bang-chung/P08/response-measurements.json). Tra commit chặng bằng `git log -1 --format='%H %s' -- docs/bao-cao/P08.md`.
- App Release tại `~/Library/Developer/PhotoAxisBuilds/83990cd22abb/DerivedData/Build/Products/Release/PhotoAxis.app`; QA EN cuối tại `QA/P08/PhotoAxis P08 en verified.app`, cùng executable UUID **FF8AFACD-DEAE-3E9C-A849-DF55BFE9834C**. QA VI completed có chữ ký/UUID cuối, còn ảnh pointer VI ghi ở QA vi verified UUID cũ như nhật ký. Bundle/results ngoài Git; log chuẩn hóa đường dẫn/ID máy.
- **Bàn giao lịch sử từ P08 sang P09 — đã thực hiện, xem mục gần nhất.** A25 còn Save/reopen; A20 còn P09/P10, A43 còn round-trip VI/EN. P09 phải giữ source bytes, params enabled/range/fractions, type/payload/matrix/clip/order/flags, shared sources và saved marker. Không khởi động lại P00.
- App 1.0.0 (1), baseline 1.0-draft.3; M1 Pro/32 GiB, macOS 27/Xcode 27, arm64/minOS14.0, ký local ad-hoc. Không remote/push/public. Recovery P11, full quota/macOS14/non-Retina/P07 pointer EN/QoS P12, ký/phát hành P13–P15 còn chưa triển khai/nghiệm thu.

Lịch sử: [P00](bao-cao/P00.md), [P01](bao-cao/P01.md), [P02](bao-cao/P02.md), [P03](bao-cao/P03.md), [P04](bao-cao/P04.md), [P05](bao-cao/P05.md), [P06](bao-cao/P06.md), [P07](bao-cao/P07.md), [P08](bao-cao/P08.md), [P09](bao-cao/P09.md). Thông tin ký/phát hành còn theo [PHAT_HANH_PUBLIC](PHAT_HANH_PUBLIC.md).
