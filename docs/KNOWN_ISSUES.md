# Tồn đọng hiện tại — build 32, 02/12/2026

- **Ký số:** bản trên GitHub Releases chỉ ký ad-hoc, chưa notarize, vì máy phát triển chỉ có chứng thư "Apple Development". macOS chặn lần mở đầu cho tới khi người dùng chọn Vẫn mở. Cần chứng thư Developer ID Application và hồ sơ notarize để phát hành bản mở được ngay.
- **Kiến trúc:** chỉ build arm64; chưa có bản cho Mac Intel.
- **Repo:** đổi tên thành `nguyenduchai/ViePhoto` (GitHub chuyển hướng địa chỉ cũ). Không còn GitHub Pages và GitHub Actions; kiểm tra bằng `scripts/check.sh` trên máy. Build cần Xcode 26 trở lên.
- Các mục của build 31 bên dưới vẫn còn hiệu lực.

---

# Tồn đọng hiện tại — build 31, 30/11/2026

- **Làm nét:** dự án cũ từng lưu bán kính hoặc ngưỡng làm nét khác mặc định vẫn mở được, nhưng nay làm nét với bán kính 1 px và ngưỡng 0, nên kết quả có thể khác một chút so với lúc lưu.
- **Cài đặt cũ không còn dùng:** các khóa `adjustment.presets.v1`, `adjustment.copy.v1` và `canvas.previewPreference.v1` có thể còn trong cài đặt máy nhưng app không đọc nữa.
- **Tệp `.paxcase` cũ:** nay chỉ là thư mục thường; dự án bên trong mở và lưu như tệp bình thường, không còn bị chặn ghi.
- Các mục của build 30 bên dưới vẫn còn hiệu lực.

---

# Tồn đọng hiện tại — build 30 (ViePhoto), 20/11/2026

- **Kho từ xa** vẫn tên `nguyenduchai/PhotoAxis`; liên kết GitHub và website giữ tên cũ cho tới khi đổi tên kho.
- **Dữ liệu cũ:** vùng cài đặt `local.photoaxis.development` được giữ lại sau khi đã chuyển sang ViePhoto. Các thư mục Application Support của bản QA cũ (`local.photoaxis.qa.*`) chưa xóa.
- **Test quét bố cục** chỉ đo chữ một dòng và khoảng cách ngang giữa các control cùng cấp. Nhãn tự xuống dòng và chữ bị rút gọn có chủ đích (tên tệp) không tính là lỗi. Chế độ tối chỉ kiểm bằng mắt ở các đợt trước, vì bố cục không đổi theo theme.
- Các mục Liquid Glass của build 26 bên dưới vẫn còn hiệu lực.

---

# Tồn đọng hiện tại — build 26 (Liquid Glass), 19/11/2026

- **Liquid Glass:** nhánh macOS 14–25 (`NSVisualEffectView`) chưa chạy trên máy macOS 14 thật; thanh trên chưa phải `NSToolbar` có item nên không tùy biến được; độ trễ khung hình với canvas tràn viền chưa đo lại trên app thật. Test bố cục native 1440×900 bị bỏ qua khi màn hình đang thu phóng 1488×837. [Báo cáo](bao-cao/LIQUID_GLASS_2026-11-19.md).

- **Cài local build 25 — DONE:** thay build 24 theo cùng quy trình; chỉ còn một app. Receipt.
- **Cài local build 24 — lịch sử:** version/build/cây file/strict signature khớp Release; mở từ Applications và thoát bình thường; chỉ còn một app. Receipt.
- **Còn mở từ đợt đánh giá:** độ trễ phần cứng chuột/bút thật cần người vẽ tay; hiện tượng mất kéo ngay sau bấm nút chỉ tái hiện bằng sự kiện tổng hợp (xem báo cáo mục 10); chưa in ra máy in vật lý; mã nguồn chưa commit.

## Lịch sử — tối ưu Mở build 23; chốt 14/10/2026

Giảm xử lý lặp trong Mở ảnh/.paxis, giữ validation và giới hạn cache. Release 23 đã cài, native mở/alpha/layers/Save PASS trong phạm vi đã kiểm 12/10. Full Debug 341=332 PASS / 0 FAIL / 9 SKIP; hai Release benchmark PASS, unique 334 PASS / 0 FAIL / 7 SKIP. [Báo cáo](bao-cao/TOI_UU_MO_TEP_2026-10-12.md).

- **Độ trễ Mở — PARTIAL:** JPEG/PNG bitmap worker giảm 3,7%/6,7%; reader dự án heavy JSON giảm 51,2%; nhập nội dung còn trong cache giảm 93–94%. Tab-ready JPEG gần như không đổi. Chưa đo cold disk/iCloud/network/chọn tệp→presentation hoặc máy đích; không khẳng định mọi file/UI nhanh hơn50%.
- **Cache provenance — FIXED:** entry chưa xác minh không được cung cấp bitmap cho nguồn import/asset dự án đã xác minh. Ca regression FAIL trước sửa trên `7d97bdd`, PASS trong final `e958c03`; giữ log trước sửa.
- **IME — CHƯA GIẢI QUYẾT:** hai Telex SKIP do context/source hiện tại không khả dụng; FAIL synthetic Telex21 chưa chứng minh đã sửa. Năm benchmark khác không chạy chặng Mở; không lấy số build 21 làm kết quả23.
- **Driver/hiệu năng — PARTIAL:** Final Debug 0 constraint warning,692 `MDB_MAP_FULL` occurrences và hai runtime QoS warnings. Chưa qualification native 60 FPS/tải dài hạn/full quota/máy đích/RAM; cache 256 MiB giữ nguyên.
- **Cài local — DONE:** build23/version/executable/Core/cây file/strict signature khớp Release; native launch/Settings23/VI/Theo hệ thống/cm đã kiểm 12/10; payload/backup đối chiếu lại chỉ đọc14/10. Backup22/interim23 còn. Signed/Gatekeeper/cài sạch chưa có. Receipt.
- **Public — CHƯA ĐẠT:** gate phần cứng/máy đích/full native/resize/VoiceOver/máy in/dataset/ký/notary/cài sạch vẫn mở;19/43build 3 lịch sử, `releaseReady=false`. Không DMG23/push/Pages trong chặng.

Các mục dưới giữ bằng chứng/tồn đọng lịch sử.

---

# Tồn đọng hiện tại — Lưu đúng định dạng build 22, chốt 12/10/2026

Lưu/Save As PNG/JPEG/HEIC/HEIF/.paxis đã triển khai và kiểm tự động/native tiếng Việt/đầu ra. Full Debug 334 ca: **326 PASS / 0 FAIL / 8 SKIP**; chín SaveFormat, sáu ProjectDocument, 18 tooling và Release PASS. [Báo cáo](bao-cao/LUU_DUNG_DINH_DANG_2026-10-11.md).

- **Cài22 — DONE local:** Applications đã cập nhật22, version/executable/Core/cây file/strict signature khớp Release, native launch/Settings22 PASS. Ban đầu hoãn vì hai tài liệu chưa lưu; chỉ thay sau khi process đã ngừng. Không quit/save/discard hoặc sửa recovery/preferences; backup21 còn. Chưa cài sạch signed/Gatekeeper trên máy đích. Receipt.
- **IME — CHƯA GIẢI QUYẾT:** hai ca Telex SKIP vì context không activate/không có nguồn Telex enabled hiện tại; không chứng minh đã sửa FAIL synthetic Telex21. VNI/Telex phần cứng/VoiceOver vẫn thiếu. Không sửa test hoặc bộ gõ để chuyển kết quả.
- **Hiệu năng/driver — PARTIAL:** sáu benchmark opt-in không chạy22. Không có constraint warning; còn676 `MDB_MAP_FULL` occurrences trong log và hai runtime QoS warnings ở ExportTests/MultiLayerPerspectiveTests. Chưa chứng nhận native60FPS, tải dài hạn, máy đích/quota. Không lấy số21 làm số22.
- **Lưu ảnh — giới hạn thiết kế:** PNG/JPEG/HEIC tổng hợp, không giữ lớp khi mở lại; .paxis giữ lớp. sRGB8-bit, JPEG nền trắng, JPEG/HEIC nén mất dữ liệu; không giữ GPS/EXIF/HDR/codec HEIF nguồn. Revision dựa size/inode/mtime, không hash hoặc khóa tệp liên tiến trình. Recovery chưa khôi phục đích lưu gốc; không thêm PSD/TIFF/RAW/PDF editable.
- **Nghiệm thu/public — CHƯA ĐẠT:** các gate phần cứng/máy đích/resize/dataset/máy in/ký/notary/cài sạch bên dưới vẫn mở. 19/43 build3 là lịch sử, `releaseReady=false`. Không DMG22/push/Pages trong chặng.

Các mục dưới là bằng chứng/tồn đọng lịch sử; không dùng 0 FAIL hiện tại để xóa FAIL hoặc qualification gap build21.

---

# Tồn đọng hiện tại — build 21, 11/10/2026

Đợt tester mới đã sửa hai lỗi vùng chọn (Esc xóa vùng cũ, ⌘D chưa dừng gesture), thêm hai regression PASS, cài Release21. Full Debug318PASS/1FAIL/6SKIP; sáu benchmark Release PASS, inventory duy nhất **324 PASS/1FAIL/0 SKIP trên325 ca**. [Báo cáo](bao-cao/KIEM_THU_TOAN_UNG_DUNG_2026-10-11.md), bằng chứng.

- **A22/IME — FAIL/PARTIAL:** synthetic Telex vẫn cho ASCII `tieengs vieetj ` thay `tiếng việt `. Đối chứng AppKit nguyên bản cũng tái hiện; chưa hardware/WindowServer Telex/VNI/composition. Không làm xanh bằng skip/paste/chuyển chuỗi trong app.
- **Native/resize — PARTIAL:** polygon VI/EN final21, privacy/OCR/Sheet/preset/printPDF/settings/project/quit đã kiểm theo scope. Hai pointer drag resize thực không đổi geometry, minimum-window vẫn CHƯA KIỂM CHỨNG. Còn full pointer/modifier/session/size/shortcut/VoiceOver/cross-display. HostedtestsPASS không thay hardwareacceptance. Full Debug/benchmark0AutoLayoutconstraintwarning.
- **Chân dung — mục thiếu fixture đã giải quyết, dataset PARTIAL:** positiveVision trên một NASAfixture1041×1325PASS, opaque579.713pixel giữ nguyên theo matchingImageIOdecoder; không chứng nhận mọi tóc/vai/phông xanh/thời gian/RAM/full40MP/máy đích. PillowJPEGdecoder so sánh ban đầu khác, diagnostic giữ nguyên; không coi pixel JPEG cross-decoder luôn bằng nhau.
- **OCR/dữ liệu — PARTIAL:** nativewhole4dòng/ROI3dòng exactPASS, HỒ đúng trên ROI mới. Không sửa OCRengine; ROI build18sai dấu chưa tái hiện ở vùng mới, còn bộ scan/ảnh thực đa dạng/full quota từng công cụ.
- **Hiệu năng — PARTIAL:** hosted48.22–54.36FPS/p9543.00ms, non-key/synthetic. Cache decoded về0 sau5stressvòng, allocator/driver còn RAM; chưa native60FPS/physicalinput/leak-free/nhiều giờ/M1-16GB. `MDB_MAP_FULL`, một cảnh báo runtime QoS ExportTests và syntheticImageIOgainmapmessages còn tronglog.
- **In/public — CHƯA KIỂM CHỨNG/BLOCKED_EXTERNAL:** PDFnative/software vàmọi3trangrenderPASS; printer/driver/giấy/màu/thựckíchthước chưa thử. macOS14/non-Retina/M1-16GB/đầy đủ A01–A43/DeveloperID/HardenedRuntime/notarization/staple/Gatekeeper/download/cài sạch chưa đóng. **`releaseReady=false`**,19/43build 3 lịch sử. Chưa push/CIremote/website/DMG21.

Các mục dưới là lịch sử, không dùng thiếu fixture/Maclock hoặc kết quả binary cũ làm trạng thái hiện tại.

---

# Tồn đọng hiện tại — build 20, 11/10/2026

Gói thiết yếu T01–T03 đã triển khai và cài local. [Báo cáo/bằng chứng](bao-cao/CONG_CU_THIET_YEU_2026-10-10.md). Full Debug 315 PASS/1 FAIL/7 SKIP; sáu benchmark Release riêng PASS, hợp nhất 323 ca duy nhất thành 321 PASS/1 FAIL/1 SKIP. Không bỏ ca FAIL hoặc cộng các lần chạy lại vào tổng.

- **A22/IME — FAIL đã biết:** synthetic Telex (`ContentEditingTests.testInstalledVietnameseInputContext`) nhận chuỗi ASCII không dấu. Đối chứng AppKit nguyên bản cũng tái hiện; chưa chứng nhận bộ gõ Telex/VNI/composition bằng phần cứng/WindowServer. Không thay bằng paste hoặc xử lý chuỗi riêng trong app để làm xanh test.
- **Chân dung — SKIP:** thiếu fixture có giấy phép cho `IDPhotoTests.testRealVisionPortraitPreservesOpaqueForegroundAndExportsTransparentBackground`. Ảnh thẻ synthetic và các luồng mask trên nguồn giữ lại đã kiểm; chưa chứng nhận mọi tóc/vai/phông xanh thật.
- **Native/resize — PARTIAL:** CUA coordinate actions ngày 10/10 từng bị `-10005 noWindowsAvailable`. Lượt cuối 11/10 đã hoạt động: VI click/đóng polygon, kéo cọ đen trên mask trong vùng chọn/Undo, kéo điểm Curves/Undo PASS trên normal window. EN light reopen/controls PASS. Chưa kiểm toàn ma trận chuột VI/EN và resize cửa sổ tối thiểu thực; hosted minimum-width/overflow PASS không thay phần còn thiếu. Cảnh báo Auto Layout của controls vùng chọn ẩn đã sửa tại `56c1997`; full Debug cuối không còn `Unable to simultaneously satisfy constraints`.
- **Hiệu năng/Metal/QoS:** `MDB_MAP_FULL` và cảnh báo dịch vụ/QoS hệ thống còn xuất hiện. Benchmark hosted là pan synthetic trên MTKView nổi, app không foreground/key, không chứng nhận 60 FPS hoặc input-to-present chuột thật. Stress 40 MP/120 MP nguồn/50 lớp/5 tab chạy 5 vòng, cache decoded về 0 sau đóng; process/driver vẫn giữ bộ nhớ, chưa chứng nhận leak-free/tải dài hạn/M1-16GB.
- **OCR/dữ liệu thực:** ROI từng sai dấu HÒ/HỒ ở build18; người dùng cần rà soát. Nhiều bộ scan, chân dung, dữ liệu thực đa dạng và full quota từng công cụ cần qualification riêng.
- **In:** native print-to-PDF/paper/layout oracle tự động PASS, PDF Bảng ảnh được render kiểm trực quan. Máy in vật lý/driver/giấy/màu/kích thước và tác vụ giấy full40MP chưa kiểm.
- **Public:** macOS14/non-Retina/M1-16GB/VoiceOver/IME thật/toàn bộ A01–A43, Developer ID/Hardened Runtime/notarization/staple/Gatekeeper/download/cài sạch còn thiếu. Bản cài ad-hoc local không thay bộ cài public; `releaseReady=false`. Mốc 19/43 PASS thuộc build3 lịch sử. Không push/remote CI/deploy/DMG20 ở chặng này.

Các mục dưới giữ làm lịch sử theo phiên bản và phạm vi của từng binary.

---

# Kiểm thử toàn ứng dụng — build 18, 07/10/2026

Đã sửa 6 lỗi UI/đầu ra, 8 ca mới PASS; full295=288PASS/1TelexFAIL/6benchmarkSKIP, sáu benchmark Release riêngPASS. Bản18 đã cài và kiểm native theo scope. [Báo cáo](bao-cao/KIEM_THU_TOAN_UNG_DUNG_2026-10-07.md).

- **A22/IME:** synthetic Telex vẫn FAIL; đối chứng NSTextView nguyên bản cũng nhận chuỗi ASCII không dấu. Chưa chứng nhận hardware/WindowServer Telex/VNI/composition; không coi paste là nghiệm thu bộ gõ.
- **OCR:** whole fixture đúng; ROI sai HÒ thay HỒ dù phạm vi đúng. Người dùng kiểm/sửa kết quả; chưa chứng nhận mọi dữ liệu và cold/warm latency trên mọi macOS đích.
- **PERF-01/02/03:** `MDB_MAP_FULL`, một QoS warning ExportTests, hosted49,21–56,15FPS/p9539,11ms; không nhận native60FPS/physical-input/long-run/leak-free/máyM1-16GB. Quota lifecycle5vòng/cache=0 chỉ scope đã đo.
- **Quota/data:** 100 ảnh nhỏ/17 trang và byte128MiB boundary đã kiểm; 100×4MP/PDF256MiB, full50pageScan/paint/privacy/face-positive và chân dung/phông xanh/giấy thực đa dạng trên máy đích còn mở.
- **Print/public:** final native VI image/PhotoSheet/PDF/guard/status không còn bị Maclock chặn. Physical printer offline; driver/giấy/màu/full40MP vẫn chưa kiểm. DeveloperID/notary/Gatekeeper cài sạch/macOS14/non-Retina/full A01–A43 còn thiếu;19/43 làbuild3 lịch sử, `releaseReady=false`. Không CI remote/deploy build18.

Các mục dưới giữ làm lịch sử theo phiên bản; không dùng trạng thái Maclock/build cũ cho bản hiện tại.

---

# In1 — build15, 07/10/2026

287ca:280PASS/1knownTelexFAIL/6opt-inSKIP;16caInPASS/Release/18policy/751VIENkeys–577refsPASS. [Báo cáo](bao-cao/IN_2026-10-07.md).

- FinalmanualVIEN/InBảngảnh bịMaclock chặn; nativeVI trướcguard đã kiểm và lưu riêngUUID. Không đồng nhất screenshot cũ với toàn bộfinalbinary. Bảnfinal đã cài/strict/tree verified, khởi chạymanualfinalchưa kiểm.
- Printerngoại tuyến, chưa đo giấy thật/kích thước/màu/driver đa dạng. NativePDFoperation và3pagePDFKit đã kiểm bằng phần mềm. Appchặn secondaryscale/N-up/khôngvừa; driver/CMYK/profile/overspray vẫn cần đánh giáthật. PDF/PPI đúng khôngchứngnhận máyin thực.
- Print1chỉ bố trí một trang choảnh hiện tại; nhiều bản cùng ảnh trên trang rồi số bản giấy ởmacOS. Khôngposter/CMYK/softproof/địnhchuẩn hộchiếu. Bảng ảnh cómultipage, tối đa256MiB PDF cùngquotaexport.
- TelexFAIL,MetalMDB_MAP_FULL/2QoSwarnings vàmọi publicgate giữ nguyên. Build15ad-hoclocal đãcài, chưaDeveloperID/notary/Gatekeeper/cài sạch.19/43làbuild3lịch sử.

---

# Ảnh thẻ — cập nhật build14, 07/10/2026

Đã tách nền/phông xanh/nativepreset và càiApplications. Full271=264PASS/1knownTelexFAIL/6opt-inSKIP;13ca mới cóVisionthậtPASS. Source/quota/stale/Undo/clip/save/PPI/nativeoutputsPASS theo phạm vi. [Báo cáo](bao-cao/ANH_THE_2026-10-07.md).

- Tóc/kính/bóng/nền phức tạp/nhiều người và quần áo cùng màu có thể cần sửa mask; chưa có cọ sửa mask, tự canh mắt hoặc retouch da. Tự động lấy tất cả chủ thể, chưa chọn riêng từng người.
- Green fixture native được chuẩn bị từ ảnh NASA đãsegmentation, không chứng nhận phông xanh thực đa dạng. Một positiveVision trên hostmacOS27 không chứng nhận macOS14/M1-16GB, full40MP/latency/RAM hay mọi chân dung cá nhân.
- TelexFAIL, MetalMDB_MAP_FULL và2QoSwarnings giữ nguyên; không gọi cả ứng dụng hếtbug.19/43làbuild3, fullacceptance/máyđích/performance/fullquota/Scan/Paint/OCR/Sheet/Privacy/kýnotary/càisạch cònmở. Bộcài14ad-hoc local, chưapublicstable.
- Build14 đã tự cài và xác nhận native từApplications, build13 backup; lịch sử bên dưới không mô tả bản hiện tại.

---

# Workspace hợp nhất — cập nhật build 13, 07/10/2026 (lịch sử)

Đã bỏ chọn Tập trung/Đầy đủ; một vùng Thuộc tính/Lớp/Lịch sử và nút thu gọn chung. 24ca liên quan + native VI/EN scopePASS, project nguồn/model/byte giữ nguyên. [Báo cáo](bao-cao/HOP_NHAT_BO_CUC_2026-10-07.md).

- Full258 vẫn251PASS/1knownTelexFAIL/6opt-inSKIP;18policy/Release/localization675khóa544refsPASS. Hai QoS warnings và Metal MDB_MAP_FULL giữ trong evidence; không nhận toàn app hết bug.
- Không benchmark lại ở chặng UI; mọi số đo P12 runtime/build12 bên dưới là lịch sử, không qualification FPS/physical-input/currentbuild13. Machine/full acceptance/IME/fullquota/public signing/install còn mở.
- Native width300pt đã xem; width260–420pt và legacy preference kiểm hosted. Chưa full native minimum/shortcut/A01–A43.19/43 vẫn build3; không tự tick thêm.
- DMG build13 ký ad-hoc local + sourceGPLv3 đã có Downloads. App trong Applications không thay tự động; người dùng cần mở đúng build13 để thấy bố cục mới. Stable public chưa đủ điều kiện.

---

# P12 runtime — cập nhật 06/10/2026, sản phẩm vẫn build 12

Đã sửa **lỗi test báo PASS khi thiếu frame trình bày**, không thay renderer/app. Full suite hiện hành258 ca:251 PASS/1 FAILTelex/6 SKIP;6 benchmarkRelease và18policy testsPASS. [Báo cáo](bao-cao/P12_RUNTIME_2026-10-06.md).

- **PERF-03:** raw3,83–37,78 FPS ở báo cáo công cụ cơ bản là lịch sử từ probe thiếu warmup/occlusion/zero-frame gating; chưa đủ kết luận regression sản phẩm. Probe mới chờ drawable thực, đếm request unique và giữ visible:148 mẫu/5 lượt/51,50–55,55 FPS/p9539,41 ms. Phạm vi floating hosted-test, không chuột thật/normal-window continuous/máyM1–16GB. App code/binary không đổi nên không nhận tăng tốc. Các lượt warmup/occlusion FAIL và số đo riêng144 mẫu được giữ.
- **A22:** simulated Telex vẫn FAIL. Native phím ASCII sau shortcut chuyển nguồn chưa chuyển dấu; HIToolbox chỉ xác nhậnABC selected, Telex/VNI enabled. Thông tin lịch sử “VNI chưa khả dụng” không còn mô tả host hiện tại, nhưng **enabled không chứng minh active/composition**. Paste/SaveAs/reopen chỉ chứng minh luồng Text/file, không chứng nhận bộ gõ.
- **PERF-01/02:** `MDB_MAP_FULL` và2QoSwarnings trong suite còn;5 vòng full quota/cache=0 không chứng nhận leak-free/driver ổn định. CPU/GPU memory dài hạn/máy đích/physical settle còn mở.
- **A39/R02:** native VI open/pan/cancel/paste/SaveAs/WebJPEG/reopen11 lớp và auditPASS theo phạm vi; không full workflow VI–EN/shortcut/layout sweep. Không có physical-input latency trace ở lượtGUI này.19/43 vẫn thuộcbuild 3; public/signing/notary/cài sạch, dữ liệuScan/fullPaint/Privacy/100 ảnh/OCRcoldwarm giữ trạng thái cũ.

Các phần bên dưới giữ làm lịch sử theo build/ngày; mục chưa có nghiệm thu không đổi thành PASS.

---

# Phạm vi build 12 — công cụ cơ bản, 06/10/2026

Gói C01–C09 đã triển khai và kiểm chứng local. Full suite 255 ca: 248 PASS/1 FAIL Telex đã biết/6 SKIP; 14 ca mới PASS. Sáu benchmark riêng và Release PASS. Native VI/EN/bản giao/DMG có bằng chứng trong [báo cáo](bao-cao/CONG_CU_CO_BAN_2026-10-06.md); phần build 11 bên dưới là lịch sử.

- Tẩy chỉ dùng trên Paint hiện/không khóa/chưa biến đổi/cùng canvas; không hỗ trợ trực tiếp ảnh/text/shape hoặc Paint đã Move/Crop/Perspective/scale. Không tự tạo lớp tẩy khi điều kiện không đúng.
- Histogram là độ sáng nguồn, không cập nhật theo Levels/không tách RGB. Vùng chọn hiện hành là state tạm từng tab, không lưu/Undo riêng; clip từng nét đã chốt thì lưu được. Căn canvas chỉ một lớp; masks/healing/Curves/lasso/pressure chưa có.
- Telex simulated test vẫn FAIL; native IME/VNI/composition chưa nghiệm thu đầy đủ. Remote CI build 12 chưa chạy.
- PERF-03: worker p95 9,00–17,26 ms; probe 64 frame pan mô phỏng p95 request→present 55,70 ms, FPS các khoảng kéo 3,83–37,78, dao động và thấp hơn probe build 11. Chưa xác định nguyên nhân bằng thử nghiệm có kiểm soát; không nhận 60 FPS/native continuous/chuột thật/máy chuẩn. Metal `MDB_MAP_FULL`, hai cảnh báo QoS, RAM/GPU dài hạn và gate target vẫn mở.
- Schema 5 cần build 12 trở lên khi dùng các tính năng mới. DMG local ad-hoc chưa Developer ID/notary/cài sạch; `releaseReady=false`. Website/CI build 10 không phải bằng chứng của build 12.

---

# Phạm vi build 11 — tối ưu hiệu năng, 05/10/2026

Cả ba nhóm tối ưu đã triển khai và kiểm thử local. Full suite có 241 ca: 234 PASS / 1 FAIL Telex đã biết / 6 SKIP opt-in; 11 hồi quy mới PASS và 6 benchmark Release riêng PASS. Hai lượt native VI đã kiểm GPU/pan/Brush/Clone/Privacy, bảng ảnh PDF/PNG, OCR ROI và lưu/mở lại, có audit độc lập; phạm vi từng source được ghi trong báo cáo. Source cuối `6807268`; chưa chạy CI remote hoặc deploy build 11. Các phần build 10 trở xuống là lịch sử.

- **PERF-03 cập nhật:** worker p95 8,80–15,57 ms trên 24 MP/10 layer; trace 27 mẫu native input → present p95 87,48 ms trên ảnh 24 MP/tối đa 5 layer. Probe cuối có 148 frame/5 lượt pan mô phỏng, 50,84–54,13 FPS. Chưa nghiệm thu FPS liên tục với chuột thật, máy M1 16 GB/macOS 14/non-Retina hoặc settle end-to-end.
- **Bộ nhớ:** cache pixel/entry có giới hạn; decoded cache rỗng sau 5 vòng lifecycle. Không nhận giảm RAM đỉnh: process benchmark trước 3 test/sau 6 test có RSS 2.668,59 → 2.673,31 MiB. Phép đo process riêng cuối có pool Metal 1.426,52 MiB, vẫn cao hơn baseline 15,8%. Metal API allocation là snapshot driver/device, không phải GPU peak; chưa chứng nhận không leak dài hạn.
- **PERF-01/02 còn mở:** `MDB_MAP_FULL` vẫn có trong logs, suite cuối còn hai cảnh báo QoS. Không xóa cache hệ điều hành hoặc tắt cảnh báo để tạo PASS.
- **OCR:** native ROI đọc đúng 3 dòng và xuất TXT, chưa đo cold/warm Vision riêng; accurate/VI/cancel giữ nguyên. Bảng ảnh giữ snapshot lúc thêm, preview 90 PPI/xuất 300 PPI; quota 100 ảnh/maximum PDF chưa nghiệm thu. Patch blur cố định sau Apply; phải rà vùng che khi di chuyển nội dung. Gợi ý gương mặt chưa nghiệm thu fixture positive.
- `.paxis` chứa nguồn dưới nét/lớp che. Chia sẻ output đã gộp và kiểm tra. Telex/VNI, native VI/EN đầy đủ, A01–A43, dữ liệu Scan thực/full batch, quota Paint/Privacy, máy đích và Developer ID/notary/cài sạch còn mở; 19/43 là nghiệm thu build 3.

[Báo cáo và số đo đầy đủ](bao-cao/HIEU_NANG_2026-10-05.md), bằng chứng.

---

# Phạm vi build10 — 05/10/2026

OCR/Bảng ảnh/Privacy hiện hành thay thế các trang hồsơ/đo/video/audit/so sánh cũ. Dự ánmanagedlegacy mởbản sao unsaved, tệp hồsơgiữnguyên. `.paxis`giữnguồn, chia sẻ bằngflattenedPNG/JPEG/PDF. Bảngảnhsnapshotlúcthêm, khôngđồngbộtheotab; draft/OCRchỉRAM, chưalưu/recovery. RasterPDFkhôngcopychữ. Captionquádàibáolỗi;4MPeach/100photos/128MiBbound. BlurpatchsauApplyfixed; underlyingcontentmove phải kiểm vùngche; facegợiýmanualreview, chưapositivefixturequalification.

Fullsuite227:223PASS/1knownTelexFAIL/3SKIP,17newPASS. Nativeprivacy/modes/Apply/Undo/Redo/SaveVIđãkiểm; nativeOCR/Bảngảnh/export/ENreopen bị giánđoạn khiMaclock, chưaPASS. Hostedexportđọcprojectnativevàindependentpixel/PDFauditPASS; khôngthaychohộpthoạiexportnative. Các gatecũIME/target/MetalQoS/performance/fullacceptance/Scan/Paint/signing/install vẫn mở; gatecase/video/measurementđượcretiredoownerremove, khôngđổiPASS.

[Báo cáo hiện hành](bao-cao/TIEN_ICH_BAO_MAT_2026-10-05.md), [hướng dẫn](HUONG_DAN_OCR_BANG_ANH_BAO_MAT.md). Các phần build3–9 dưới là lịch sử.

---

# Phạm vi bản phát triển build9 — 04/10/2026

Cài đặt native sáu nhóm có Tối/Sáng/Theo hệ thống; theme/liveworkspace không sửa pixel hoặc History. Recovery luôn bật10/30/60giây, đổi từ chu kỳ chờ tiếp theo. Exportdefaults chỉ ảnh hưởng hộp thoại mở mới. Ngôn ngữ cần khởi động lại; cọ mặc định chỉ áp tài liệu thêm mới. Reset chỉ nhóm hiện tại.

OCR đã có **Hủy nhận dạng chữ**, bỏ kết quả muộn và không ghi audit chưa hoàn tất. macOS có thể chưa dừng worker ngay; OCR mới báo bận cho đến worker thoát, chỉnh sửa vẫn hoạt động. Cold/warmruntime/mọiOS/máyđích vẫn chưa đạt qualification; không dùng nút hủy làm bằng chứng OCRcoldhoàn tất. Lịch sử build8 bên dưới mô tả tình trạng trước sửa.

Fullsuite210ca206PASS/1FAILTelexmôphỏng/3SKIPbenchmark; CI205PASS/0FAIL/5SKIP do không cóTelexcontext và desktopgiới hạn. Không bỏ FAILlocal. Benchmarkriêng3PASS nhưng Perspectiveworker23%≤33,333ms chưa đạt mục tiêu và không là nativeFPS. MDB_MAP_FULL/Metal-QoS tiếp tục đánh giá. Minlayout chỉ kiểm hosted; resizeattempt native chưa thành công. A01–A43/máyđích macOS14/non-Retina/M1-16GB/IMEVNI/realdata/Scan/Paint/fullquota/cài sạch/DeveloperID/notary tiếp tục mở.19/43làbuild3lịch sử.

[Báo cáo build9](bao-cao/CAI_DAT_KIEM_THU_2026-10-04.md), [Cài đặt](HUONG_DAN_CAI_DAT.md).

---

# Phạm vi bản phát triển build8 — 04/10/2026

Phân tích/Đầu ra dùng tab đang mở; với tab thường, nguồn phân tích là PNG dựng từ committed canvas. Chốt/cancel draft Crop/Scan/chữ trước khi phân tích. Lưu phiên thành hồ sơ để giữ OCR/đo/vùng che/log; chưa recovery phiên tạm sau crash. Sửa canvas phải phân tích/hiệu chuẩn/rà soát lại; hồ sơ snapshot đã lưu không tự cập nhật theo tab thường. OCR tab hồ sơ vẫn dùng nguồn tiếp nhận; tab thường dùng canvas hiện tại. Checkpoint so sánh tab thường giữ lúc mở tab, tăng lifetime nguồn COW cho tới khi đóng tab; maximum quota/performance vẫn cần qualification. Không nhận bản dựng là file gốc hay đầy đủ lịch sử trước tiếp nhận.

Con trỏ tool/hover/modifier/drag dùng NSCursor native; pressure/tablet, custom brush/healing/masks không thuộc chặng này. Các gate Telex/VNI/macOS14/non-Retina/M1-16GB/hiệu năng/full quota/DeveloperID/notary/cài sạch tiếp tục mở; nghiệm thu19/43 thuộc build3 lịch sử. [Báo cáo](bao-cao/OPEN_IMAGE_CURSOR_2026-10-04.md).

---

OCR cold native bản cuối build8 chưa trả kết quả qua nhiều lần quan sát; QA đã ghi trạng thái, quit và mở lại tài liệu đã lưu. Case thử cuối không có OCR event. Lượt ROI3dòng/xác nhận trước sửa guard Save không thay nghiệm thu OCR cold/warm trên bản cuối/máy đích. [Bằng chứng phạm vi](bao-cao/OPEN_IMAGE_CURSOR_2026-10-04.md).

# Phạm vi bản phát triển build7 — 03/10/2026

Thước/Cài đặt/trang workspace đã được cải tiến. Thước mm/cm/in theo PPI thể hiện kích thước in, không suy kích thước vật trong ảnh; dùng Hiệu chuẩn ở Phân tích. Cọ mặc định chỉ ảnh hưởng tài liệu thêm mới. Ngôn ngữ cần khởi động lại app. Các gate IME/macOS14/non-Retina/hiệu năng/DeveloperID/notary/cài sạch tiếp tục mở; nghiệm thu19/43 thuộc build3 lịch sử. [Báo cáo build7](bao-cao/WORKSPACE_UI_2026-10-03.md).

# Paint1 và live preview — build6, 03/10/2026

- Brush/Clone cơ bản có chuột, không pressure/tablet/eraser/healing/texture/mask. Mẫu clone đóng băng; muốn lấy thay đổi vừa sửa phải lấy mẫu lại. Lấy mẫu có thể chờ render/encode canvas đầy đủ.
- Nét/ROI/source/History có quota; không chứng nhận full quota hoặc native60FPS/máy đích từ fixture nhỏ. Inset/Scan có coalescing và bỏ tác vụ cũ, không phải deadline FPS.
- Project có paint là schema4, app trước build6 từ chối; nguồn/mẫu còn nhúng kể cả ngoài crop hoặc dưới nét phủ. Dùng output đã rà soát khi chia sẻ.
- Local Telex event test vẫn FAIL, benchmark opt-in SKIP; warning MDB_MAP_FULL và QoS cũ tiếp tục qualification. Full nghiệm thu A01–A43, macOS14/non-Retina/M1-16GB/ảnh thực/DeveloperID/notary/cài sạch còn mở. 19/43 là build3 lịch sử.

# Workspace tích hợp — build5, 03/10/2026

Đã hợp nhất Điều tra vào Sources/Analysis/Output của workspace, bỏ menu/window/form modal riêng. Native VI/EN scoped OCR/đo/đối chiếu/PNG và9testmới PASS; full168ca164PASS/1knownTelexFAIL/3benchmarkSKIP. [Báo cáo](bao-cao/HOP_NHAT_WORKSPACE_2026-10-03.md).

- OCR native cold vẫn chờ đáng kể trong Vision compute. CPU chỉ được đặt ở stage công bố hỗ trợ; chưa chứng minh hết độ trễ trên mọi stage/máy. Cần đo cold/warm độc lập trên hệ điều hành đích.
- Không nhận full nghiệm thu A01–A43 trên build5;19/43 build3 giữ lịch sử. IME/macOS14/non-Retina/M1-16GB/Metal-QoS/quota/DeveloperID/notary/cài sạch vẫn mở.
- PDF/video native không được rerun toàn bộ trong chặng hợp nhất; regression backend đã chạy trong fullsuite. Tính năng mới chọn điểm/vùng đã có, nên thông tin “clickpoints chưa triển khai” ở mốc lịch sử bên dưới không còn hiện hành.

# Scan1 — build4, 03/10/2026

Scan đã triển khai local: phát hiện trang/góc, làm sạch giấy, nắn bow thủ công và batch1–50ảnh với PNG/project/PDF/manifest. [Báo cáo](bao-cao/SCAN_2026-10-03.md), [hướng dẫn](HUONG_DAN_SCAN.md). Không còn ghi các chức năng này là chưa xây.

- SCAN-01: cần bộ giấy/sách chụp thực được phép dùng: chữ ký/nét mảnh/mực nhạt/bóng mạnh/biên khó. Tăng whitening/threshold có thể bỏ nét hoặc thay hình thức mực, phải rà từng trang.
- SCAN-02: nắn cong là chỉnh bow hai trục thủ công, chưa tự dựng3D mọi trang sách/nếp gấp. Chú thích layer khác không theo bow; kiểm vị trí.
- SCAN-03: đã thử batch nhỏ và rollback lỗi/Cancel, chưa qualification50trang ở fullquota/thời gian/memory/máy macOS14/M1-16GB. Một call Vision/GPU/ImageIO đang chạy không bị ngắt giữa call. Crash có thể để staging ẩn. Chưa import PDF/TIFF/batchOCR.
- SCAN-04: Scan project dùng schema3; build3 cũ từ chối mở. File nguồn/GPS/pixel crop vẫn nhúng trong project. Batch không phải bản hồ sơ đã che hoặc chain-of-custody.
- Các gate IME/máy đích/Metal-QoS/ký/notary/cài sạch bên dưới vẫn mở; 19/43 là bằng chứng baseline build3, chưa nghiệm thu lại toàn bộ trên build4.

# Cập nhật GitHub/Pages03/10/2026

Repo và website đã public cùng target `nguyenduchai/PhotoAxis`, GPL-3.0-only, hỗ trợ GitHub Issues. Target/source visibility/hosting/license/Issues không còn chưa chốt; phần publisher pháp lý/Team/namespace/notary/cài sạch vẫn thiếu.

- CI Xcode16.4 phát hiện UndoManager callback thiếu ngữ cảnh MainActor: sửa `MainActor.assumeIsolated` để giữ callback đồng bộ và kiểm executor. CI tiếp theo phát hiện test HDR dùng API SDK26; phép đo phụ chỉ biên dịch khi compiler≥6.2, các kiểm HDR/SDR/metadata/pixel vẫn chạy SDK15.
- CI cuối source78adb1b **143PASS/0FAIL/5SKIP**, Debug/test/ReleasePASS; SKIP3benchmark/Telexcontext/màn hình không đủ900pt. Hai metricfixtureHDR khác trênmacOS15 được ghi điều kiệnOS, các kiểmbyte/SDR/pixel/metadata vẫn chạy. HDR/layoutlocal2PASS. Không đóng nghiệm thu thiết bị/IME/hiệu năng từ CIgreen.
- Local fullsuite sourceb267165: **144PASS/1FAIL/3SKIP**,148total. FAIL `testInstalledVietnameseInputContext`: sự kiện NSEvent mô phỏng trả `tieengs vieetj ` thay `tiếng việt `. Không xóa/bỏ test để tạo PASS; VI physical typing lịch sử vẫn có, nhưng A22 cần kiểm hoàn chỉnh và EN/VNI. HDR riêng sau sửa guard PASS. Bằng chứng.
- Metal MDB_MAP_FULL và priority-inversion warning vẫn xuất hiện. Website public không chứng nhận bộ cài/hiệu năng/IME.

# PhotoAxis 1.0.0 (3) — tồn đọng nghiệm thu, 03/10/2026

Đây là bản phát triển local, chưa có bản public. Các gate bên ngoài chưa được người dùng thay đổi phạm vi. `releaseReady=false`; không có xác nhận R02.

| ID | Mức ảnh hưởng | Tình trạng/bằng chứng | Điều kiện xử lý |
| --- | --- | --- | --- |
| QA-01 | Chặn nghiệm thu A22/A34/A42 | P12-native2 đã gửi phím ASCII thành tiếng Việt2dòng trên UI VI;Return/CmdReturn/Save/Escape đúng,file không đổi sau Cancel. EN nguồn nhập chưa xác minh, VNI disabled/chưa kiểm;marked-text cụ thể/shortcut/font/cỡ/căn lề đầy đủ còn thiếu. Suite trước IME SKIP | Có VNI/nguồn nhập thực đúng ở từng cửa sổVI–EN,kiểmcomposition/shortcut/đa dòng/commit/cancel;không dùng CLI TIS currentABC thay input context app |
| QA-02 | Còn nghiệm thu native tổng thể | P12-native2 chốt A04/A07/A26 qua nativeVI/EN build3;19/43PASS. Investigation build3 giữ phạm vi riêng. Còn full shortcut/layout/background-close toàn editor; CUA resize cạnh/góc ở lượt lịch sử chưa thay kích thước | Kiểm thủ công/công cụ resize tại1100×700/1280/1440pt;rà shortcut/tooltip/focus và crop/transform/close trong tác vụ nền.Không coi lỗi công cụ là lỗi app |
| QA-03 | Chặn phạm vi hỗ trợ/R02/R07/R08 | Host mới nhất M1 Pro32GiB/macOS27.0.1/Retina2×/Xcode27. Build minOS14 không chứng minh runtime macOS14. Simulated viewport1× không thay non-Retina thật | Máy/tài khoản sạch macOS14 và màn hình1×; máy chuẩn M1/16GB hoặc quyết định phạm vi khác rõ của người dùng |
| PERF-01 | Cần đánh giá GPU/logging trước chốt A37 | Console nhiều `(Metal) mdb_txn_commit … MDB_MAP_FULL`. Pixel/render/stress tests vẫn PASS. Process QA có Metal `archiveUsage.db/data.mdb` 131072 byte; CI probe độc lập không module/kernel PhotoAxis không tái hiện warning. Chưa chứng minh nguyên nhân là OS/driver hay app | Instruments/log filter trên native cuối, khoanh kernel/context/cache; giữ warnings trong bằng chứng, không tắt checker/xóa cache hệ thống để tạo PASS |
| PERF-02 | Cần đánh giá độ trễ native | Suite build3 hiện144PASS/0FAIL/4SKIP còn một priority-inversion warning ở ExportTests HDR prepare dòng113; console Metal MDB_MAP_FULL vẫn xuất hiện. Hai warning P11 là lịch sử. Test xanh không giải quyết QoS | Thu stack/Instruments khi desktop hoạt động; chỉ sửa scheduling có bằng chứng. P12 test-summary ghi warning thực của lượt mới |
| PERF-03 | Chặn chốt hiệu năngA36 | Benchmark build3 mới3PASS,corner worker median34,57ms/p9540,91ms,max65,09ms,chỉ31%≤33,333ms so với98% ở lượt lịch sử. Tải/cache chưa được kiểm soát; chưa xác nhận regression sản phẩm. Test assertion workerp95≤100ms không chứng nhận30fps | Profile với tải được ghi,đo input-to-present/frame native,máyM1-16GB;không chọn lượt nhanh nhất làm kết luận. Benchmark console/tmp không còn sau refresh nên runtimeWarnings=[] không chứng minh hết Metal warning |
| DIST-01 | Chặn P13/P15 | Keychain có Apple Development nhưng không có Developer ID Application. Chưa Team/bundle ID/UTI/notary profile chính thức | Chủ dự án cấu hình Developer ID/Keychain và cung cấp tên profile/identity/Team; không gửi khóa riêng/password/token vào chat |
| DIST-02 | Chặn P14/P15 | Không Git remote, chưa owner/repo/source visibility/website/publisher/support/license/giá | Chủ dự án cung cấp các giá trị; không suy từ Git author, không tự tạo repo/đổi visibility/gán MIT hoặc giá |

**UI-01 — đã sửa:** refresh/tab/zoom có thể ghi đè tiến độ Save/Export bằng trạng thái Saved. Commit 787e3d1 giữ taskProgress; regression vi/en và native Cancel40MP PASS, 113 PASS/0 FAIL/4 SKIP. Sửa này không thay renderer/atomic writer. Xem [P15-native](bao-cao/P15-native.md).

Không phát hiện mất nguồn, sai marker, sai clip hoặc crash sản phẩm trong các lượt tự động/native synthetic đã lưu. Kết luận đó chỉ áp dụng dữ liệu/host đã thử, không phải chứng nhận không còn lỗi trên mọi môi trường. Memory/Metal allocated là snapshot và high-water trong process XCTest; 5 vòng không đủ khẳng định không leak hoặc GPU ổn định dài hạn.

## Investigation 1 — giới hạn còn lại

I01–I10 triển khai/kiểm chứng local, không phải chứng nhận forensic hoặc public. Báo cáo. Xcode first-launch setup exit69 của assessment trước đã xử lý; build/test hiện chạy PASS trên macOS27.0.1.

| ID | Mức ảnh hưởng | Tình trạng | Điều kiện xử lý |
| --- | --- | --- | --- |
| INV-01 | Cần đo dung lượng/latency thực tế | Chưa chạy native toàn100ảnh/10GiB/32MiB/10.000event. Manifest full-model có thể chạm32MiB trước event quota; journal serialized và có I/O trong ngữ cảnh UI | Đo hồ sơ được phép dùng ở các mức tải, latency/RSS/GPU và lỗi ổ đĩa/filesystem; không dùng test nhỏ thay phép đo |
| INV-02 | Giới hạn quy trình bảo quản | Hash nối/state digest kiểm sai khác nội bộ; raw0444, không mã hóa/chữ ký/timestamp độc lập; operator/time là khai báo và đồng hồ máy | Quy trình tổ chức đối chiếu/biên nhận/sao lưu/kiểm quyền riêng; chữ ký/kho tập trung là phạm vi sau |
| INV-03 | Cần nghiệm thu thao tác/máy đích | Binary cuối native VI/EN case/Save/verify/PNG/PDF/log/pan/zoom/swipe PASS; physical pinch, IME, file camera/macOS14/1×/reference hardware còn thiếu | Máy đích và dữ liệu được phép dùng, ghi bằng chứng đúng binary; kéo ảnh ngoài viewport dùng Reset |

**INV-FIX-01…03 — đã sửa:** output sharing I/O rời main thread; comparison drag tính từ vị trí con trỏ; giữ archive intake khi Delete → Save → Undo. Source826bebf,130testPASS và native final provenance. Native QA Save Panel dán absolute path vào ô tên từng tạo tên có dấu `:`; đã chọn folder/tên đúng và di chuyển file QA ra khỏi repo. Không xóa event bắt đầu thiếu receipt. `.paxis` thường schema1 giữ nguyên, case working schema2; bộ cài D54/build1 không chứa phần mở rộng này.


## Investigation 2 — giới hạn còn lại

I11–I14 DONE local; báo cáo. Native/automated dùng fixtures tự tạo trên host27.0.1, không phải chứng nhận xử lý mọi ảnh/video hoặc đo vật chứng. Case chuyển schema2 khi thêm analysis; app Investigation1 cũ từ chối mở schema2.

| ID | Ảnh hưởng | Tình trạng/điều kiện xử lý |
| --- | --- | --- |
| INV2-01 | Khả dụng và độ đọc OCR | Runtime host có `vi-VT`; thiếu `vi-*` thì disabled/từ chối rõ. Chưa kiểm macOS14 hoặc cả OS hỗ trợ. Cần dữ liệu được phép dùng/đa font/chữ mờ/cold-warm; ROI tab hồ sơ tham chiếu nguồn intake chuẩn hóa; tab thường build8 dùng snapshot committed canvas hiện tại. OCR không chứng minh chữ đúng; người dùng xác nhận riêng. |
| INV2-02 | Độ trễ OCR lần đầu | Lượt đầu trước bản cuối quan sát khởi tạo model Apple khoảng79,6giây; lượt ấm synthetic nhanh. Worker/spinner/chuỗi bận đã có, chưa đo budget cold/warm trên máy đích. Không nhận quan sát cũ là benchmark cuối. |
| INV2-03 | Phạm vi video | Test/native MOVH.264VFR/rotation/ordinal/PTS nguyên/hash PASS. Chưa bộ codec/camera/longclip/4K/HDR/máy đích;512MiB/file,20video,1track,100.000sample và120sdecode. PNG SDR8bit dẫn xuất; offset tương đối giữPTSgốc/căn cứ, không tự suy giờ quay tuyệt đối. |
| INV2-04 | Độ chính xác đo ngoài thực địa | Một tỷ lệ uniform từ thước/căn cứ do người dùng khai báo; fixture50cm/100cm² PASS và model thay đổi làm calibration stale. Chưa tự kiểm camera/mặt phẳng/lens/depth hoặc tính độ không đảm bảo; cần phương pháp/thước/hình học được kiểm độc lập khi dùng ảnh thực. |
| INV2-05 | Full quota/manifest/latency | Chưa đo100OCR/100calibration/500measure/100frame/20video, tổng10GiB/32MiB/10.000event trên máy16GB.32MiB có thể đạt trước quota danh nghĩa; journal/fullmodel I/O cần đo native dưới tải và lỗi filesystem. |
| INV2-06 | Usability/đầu ra dữ liệu riêng tư | Tọa độ nhập ô số, chưa click chọn điểm/timeline/player/batchOCR/full-text search/PDFautoOCR–measuretable. JSON phân tích unredacted chứa raw/confirmed chữ và nguồn; xuất trước event sau là snapshot đúng thời điểm. Cần rà soát riêng trước chia sẻ, không coi PNG/PDF đã che làm sạch JSON/case. |

**INV2-FIX — đã sửa:** suffix container cho video nguồn, fixture resource path, temp cleanup ENOENT, spinner và tọa độ người đọc được. Source0169bf5;144testPASS, native final và localDMG3 đã có. Lỗi detachDMG trung gian exit16 đã xử lý mount do tác vụ tạo và retry finalPASS; không liên quan chứng nhận public.
