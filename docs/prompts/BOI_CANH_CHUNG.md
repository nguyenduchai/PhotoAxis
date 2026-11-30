# Điều chỉnh đã duyệt 11/10/2026 — Lưu đúng định dạng

Người dùng yêu cầu: “khi phần mềm mở hoặc chỉnh sửa ở dạng file nào thì save dạng file đó luôn”. Lưu/⌘S ghi lại PNG/JPEG/HEIC/HEIF hoặc .viephoto đang mở ở cùng đường dẫn; Lưu thành có bộ chọn định dạng và đổi đích cho các lần lưu tiếp theo. Tài liệu mới mặc định .viephoto, clipboard mặc định PNG. Đây là ngoại lệ được người dùng ủy quyền đối với baseline chỉ lưu dự án/không ghi đè ảnh nguồn trên đĩa. Nguồn nhúng và schema dự án vẫn giữ nguyên; lưu ảnh là đầu ra tổng hợp. Không mở rộng sang PSD/TIFF/RAW/PDF editable. [Hướng dẫn](../HUONG_DAN_LUU_DUNG_DINH_DANG.md).

---

# Bối cảnh chung cho mọi prompt ViePhoto

## Thẩm quyền và phạm vi

Người dùng đã duyệt `docs/DAC_TA_V1.0.md`, bản **1.0-draft.3**, và yêu cầu bộ prompt xây dựng đến public. Kênh phát hành đã chọn là **tải trực tiếp từ website/GitHub Releases**. Không hỏi lại các quyết định này. Bản đặc tả ưu tiên hơn mockup, tài liệu định hướng cũ và ví dụ trong prompt khi có khác biệt.

Mỗi lần thực hiện một prompt: đọc hướng dẫn repository nếu có, đặc tả, checklist, tài liệu phát hành và trạng thái thực hiện; kiểm tra checkout/Git thực tế trước khi sửa. Không khởi tạo lại repo, xóa thay đổi đang có hoặc giả định mã nguồn còn trống. Các đường dẫn trong bộ prompt tính từ gốc repo ViePhoto, không phải từ thư mục `docs/prompts`.

**Bản sản phẩm:** ViePhoto 1.0; **bản public đầu tiên:** 1.0.0; **mã đặc tả:** 1.0-draft.3; **schema `.viephoto`:** version 1. Không dùng mã đặc tả làm số phiên bản ứng dụng.

Các phần mở rộng sau baseline đã được người dùng yêu cầu riêng: [Investigation](../DAC_TA_GOI_DIEU_TRA.md), [mở rộng điều tra](../DAC_TA_MO_RONG_DIEU_TRA.md), [Scan1](../DAC_TA_SCAN.md) và [Paint1/preview tự động](../DAC_TA_PAINT.md). Ngày03/10/2026, yêu cầu thêm Brush/Clone Stamp ghi đè ngoại lệ “không tự thêm brush” bên dưới trong đúng phạm vi Paint1. Build6 dùng schema4 khi có paint,3 khi Scan,2 khi working điều tra và1 cho baseline; reader1–4. Luôn đọc tiến độ/binary/checkout hiện tại, không suy schema/build hiện tại chỉ từ baseline lịch sử.

Ngày 07/10/2026, người dùng yêu cầu [Ảnh thẻ 1](../DAC_TA_ANH_THE.md): tách nền, xử lý phông xanh và tạo ảnh thẻ. Ngoại lệ được ủy quyền cho Vision nhận diện mask trên máy; không sinh ảnh, không vẽ lại khuôn mặt, không có dịch vụ AI/cloud. Kết quả là lớp raster thông thường, giữ ảnh gốc ẩn/Undo; không thêm menu điều tra riêng hoặc chế độ bố cục thứ hai. [Hướng dẫn](../HUONG_DAN_ANH_THE.md). Build14; không thay gate nghiệm thu baseline/public.

Ngày07/10/2026, người dùng yêu cầu [In1](../DAC_TA_IN.md): in tài liệu đang mở/ảnh thẻ với preview bố trí và PDF/nativeprinter; Bảng ảnh có lệnh In theo ngữ cảnh. Giữ nguồn và History, full-resolution composite chỉ gồm lớp nhìn thấy; không tự thu nhỏ kích thước thực. [Hướng dẫn](../HUONG_DAN_IN.md). Build15; gate public không thay.

Ngày **10/10/2026**, người dùng giao chốt các tính năng cần thiết cho nghề nghiệp để tránh phình ứng dụng. [Gói thiết yếu](../DAC_TA_TINH_NANG_THIET_YEU.md) thu gọn danh sách Photoshop trước đó thành E01–E05 (vùng chọn đa giác, mặt nạ lớp ảnh, Curves tổng hợp, cân bằng trắng, làm nét) và Q01 (mẫu bố cục Bảng ảnh). Phạm vi mask/vùng chọn này là ngoại lệ đã chốt đối với baseline bên dưới; không tự kéo theo Magic Wand, Groups, blend/gradient/styles, healing/warp, PSD/RAW hoặc AI sinh ảnh. **T01–T03 DONE local, source `3bd8ecf` + sửa bố cục `56c1997`, build 20 đã kiểm thử và cài Applications ngày 11/10/2026**; 20 ca mới PASS, inventory duy nhất 321 PASS/1 known Telex FAIL/1 portrait-fixture SKIP. Native VI/EN có phạm vi/binary riêng; ma trận pointer/resize đầy đủ, máy đích/ký/cài sạch và gate public vẫn mở. Schema 6 khi dùng payload mới, reader 1–6. [Báo cáo triển khai build20](../bao-cao/CONG_CU_THIET_YEU_2026-10-10.md). Yêu cầu tiếp tục gói này đọc tiến độ thực tế; không dựng lại menu Điều tra hoặc workspace thứ hai. Không coi tài liệu chốt là tính năng đã có hoặc bằng chứng nghiệm thu.

**Đợt tester hiện tại 11/10/2026:** source `ae5f965`, **build21 đã cài và mở tại Applications**, sửa Esc/⌘D vùng chọn; full Debug318PASS/1FAIL/6benchmarkSKIP, sáuReleasebenchmarkPASS, unique325=324PASS/1knownTelexFAIL/0SKIP. Một positiveVisionfixtureNASA có provenance đã chạy, không còn fixtureSKIP trong đợt mới. Native VI/EN/PDF/ZIP/OCR có bằng chứng theo scope, resize thật vẫn chưa kiểm (drag không đổi geometry), máy đích/IMEhardware/VoiceOver/longrun/máyin/fullA01–A43/ký/cài sạch chưa đóng; `releaseReady=false`. [Báo cáo tester mới nhất](../bao-cao/KIEM_THU_TOAN_UNG_DUNG_2026-10-11.md). Đọc đây cùng tiến độ thay vì lấy số build20lịch sử làm hiện hành.

## Build và cài local — cập nhật theo yêu cầu 10/11/2026

Người dùng yêu cầu “ghi nhớ: build và tự cài đặt vào Application bản mới nhất”. Sau khi hoàn tất thay đổi và kiểm tra phù hợp, build Release rồi tự cài/cập nhật `/Applications/ViePhoto.app`, xác minh version/build, chữ ký và binary/cây file khớp bản đã kiểm; mở và kiểm tra app nếu phiên hiện hành cho phép. Đây là ủy quyền cài/cập nhật local thường xuyên, không cần hỏi lại chỉ vì thay app.

Ngày **10/11/2026**, người dùng yêu cầu “dọn sạch các phiên bản cũ, chỉ để lại 1 phiên bản chính thức mới nhất” và ghi nhớ cho những lần build sau. **Chỉ giữ một app đã kiểm tại `/Applications/ViePhoto.app` sau bàn giao.** Backup chỉ tồn tại tạm trong quá trình thay thế; khi bản mới đã được xác minh và chạy được, xóa backup cũ, bản QA/review/trung gian, app trùng và gói cài/mã nguồn đóng gói cũ. Nếu tạo bộ cài, chỉ giữ bộ cài của phiên bản hiện hành cùng mã nguồn/checksum tương ứng. Nếu bản mới lỗi, giữ hoặc khôi phục bản đang hoạt động; không xóa bản tốt trước khi xác minh xong. Quy tắc này thay yêu cầu giữ backup lâu dài trong các báo cáo trước. Giữ nguyên repository, Git history, mã nguồn, tài liệu người dùng và bằng chứng kiểm thử; các đường dẫn binary trong receipt lịch sử có thể đã được dọn theo chính sách mới. [Báo cáo dọn bản cũ](../bao-cao/DON_PHIEN_BAN_CU_2026-11-10.md).

Không force quit hoặc bỏ tài liệu chưa lưu. Khi tài liệu chưa lưu cản cập nhật, bảo toàn phiên và chờ đóng an toàn. Đây là quy trình làm việc của trợ lý, không phải updater hay tác vụ xóa tự động trong sản phẩm, không thay quyền push/public hoặc gate Developer ID/notarization.

## Các ràng buộc đã duyệt

- macOS 14+, Apple Silicon; Swift/AppKit, MetalKit/Core Image; SwiftUI chỉ bổ trợ khi phù hợp. Không thay ứng dụng native bằng Electron, webview hay mockup chạy trong trình duyệt.
- Workspace tối theo Photoshop; giao diện Tiếng Việt và English, lựa chọn Theo hệ thống/Tiếng Việt/English. Nội dung tài liệu không phụ thuộc ngôn ngữ UI.
- Offline, không tài khoản, không cloud/telemetry/AI/subscription/updater tự động. Trang phân phối nằm ngoài ứng dụng; tài khoản Apple/GitHub là của nhà phát triển, không phải yêu cầu đăng nhập cho người dùng app.
- Layer ảnh/chữ/hình, Normal, chọn một layer; công cụ và giới hạn theo đặc tả. Không tự thêm PSD/RAW, brush, mask, Intel hoặc App Store.
- Perspective Crop tác động toàn tài liệu, gồm layer ẩn/khóa; giữ nguồn, loại layer, ma trận và clip. Không flatten để né khó khăn. Layer mới sau crop dùng canvas đã nắn.
- `.viephoto` là một file ZIP có `document.json`, `assets/`, `preview.png`; lưu an toàn, nguồn nhúng. Không lẫn với DMG phân phối ứng dụng. PNG/JPEG là ảnh xuất.
- Dữ liệu tối đa: cạnh 8000 px, 40 MP canvas/mỗi nguồn, 50 layer, 120 MP nguồn duy nhất/tài liệu, 5 tab; lịch sử 100 bước/128 MiB. Kiểm tra giới hạn trước cấp phát.

## Cách thực hiện một chặng

1. Xác minh đầu vào và phụ thuộc của chặng. Nếu có hạng mục trước thiếu bằng chứng, kiểm tra hoặc sửa phần bắt buộc trước; không đánh dấu DONE theo lời nhắn cũ.
2. Thực hiện mã nguồn, UI, tài liệu và kiểm thử đến khi đầu ra của chặng dùng được. Mọi UI của chức năng chưa có phải disabled rõ theo ngữ cảnh; không trả thông báo thành công giả.
3. Chọn giải pháp đơn giản, có thể bảo trì; ghi quyết định đáng kể vào `docs/QUYET_DINH_KY_THUAT.md`. Không cần hỏi từng lựa chọn kỹ thuật thuận nghịch trong phạm vi đã duyệt. Việc thiếu tài khoản ký/phát hành không cản các phần phát triển local độc lập.
4. Dịch chuỗi vi/en ngay khi thêm tính năng. Các fixture hình học, file mẫu và ảnh chụp dùng dữ liệu tự tạo/được phép sử dụng; không dùng file cá nhân ngoài phạm vi yêu cầu.
5. Chạy kiểm tra phù hợp với thay đổi; ưu tiên geometry/model/file integrity/render và luồng người dùng. Không viết test chỉ lặp lại implementation. UI phải kiểm tra trên app native, không dùng mockup HTML làm bằng chứng.
6. Ghi lệnh, cấu hình, kết quả và đường dẫn bằng chứng vào `docs/bao-cao/Pxx.md`. Phân biệt PASS, FAIL, CHƯA KIỂM CHỨNG; không tick checklist khi chỉ compile thành công. Log phải bỏ thông tin nhạy cảm.
7. Cập nhật `docs/TIEN_DO_TRIEN_KHAI.md` và checklist tương ứng. Trạng thái chặng: TODO, IN_PROGRESS, BLOCKED_EXTERNAL hoặc DONE; mục bị chặn phải có nguyên nhân, việc đã xong và thông tin chính xác cần bổ sung.
8. Tạo commit local cho thay đổi của chặng sau khi kiểm tra, nếu danh tính Git đã có. Nếu chưa có, giữ thay đổi và báo rõ, không tự bịa danh tính. Không đưa chứng thư, khóa riêng, token, DerivedData, recovery cá nhân hoặc bộ cài lớn vào Git. Không tự push/publish ở P00–P14; P15 thực hiện phát hành theo yêu cầu của chính prompt đó.

Không tự đổi visibility repository. Public binary không đồng nghĩa public source. Các thao tác ghi đè/xóa dữ liệu người dùng không nằm trong phạm vi xây dựng thông thường.

## Mẫu bàn giao bắt buộc

- Chặng và trạng thái thực tế; đầu ra có thể mở/chạy.
- Thay đổi chính và lý do; ID yêu cầu Fxx, kiểm tra Axx/Rxx liên quan.
- Lệnh đã chạy, kết quả, cấu hình máy/OS, liên kết báo cáo/ảnh/file thử; phần chưa kiểm chứng.
- Commit nếu có; lỗi/tồn đọng có mức ảnh hưởng và người/điều kiện cần xử lý.
- Chặng tiếp theo và điều kiện có thể bắt đầu. Không hỏi lại việc triển khai nội dung đã duyệt.

Prompt của một chặng chỉ yêu cầu chặng đó. Khi người dùng yêu cầu “tiếp tục”, đọc tiến độ thực tế và làm chặng chưa hoàn thành đầu tiên, không khởi động lại từ P00. Nếu người dùng yêu cầu chạy nhiều chặng liên tiếp, tiếp tục trong phạm vi họ giao.
