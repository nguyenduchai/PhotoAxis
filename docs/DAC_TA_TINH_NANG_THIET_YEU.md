# PhotoAxis — gói bổ sung thiết yếu cho công việc

Ngày chốt: **10/10/2026** (Asia/Ho_Chi_Minh).

Người dùng giao chốt những tính năng cần thiết cho nghề nghiệp để tránh phình ứng dụng, sau danh sách công cụ Photoshop được đề xuất ngày 08/10/2026. Phạm vi này thu gọn và thay thế gói ba chặng rộng trong lời đề xuất trước đó. Công việc hướng tới: xử lý tài liệu scan, xem/làm rõ ảnh, OCR tiếng Việt, che thông tin, lập bảng ảnh, ảnh thẻ và In.

**Trạng thái: DONE triển khai T01–T03, kiểm thử phù hợp và cài local ngày 11/10/2026.** Source `3bd8ecf` + sửa bố cục `56c1997`, PhotoAxis 1.0.0 build 20. Full Debug 323 ca:315 PASS/1 FAIL Telex/7 SKIP; sáu benchmark Release chạy riêng PASS, inventory duy nhất 321 PASS/1 FAIL/1 SKIP. 20 ca mới PASS. [Hướng dẫn](HUONG_DAN_CONG_CU_THIET_YEU.md) và [báo cáo kiểm thử](bao-cao/CONG_CU_THIET_YEU_2026-10-10.md). Gate public vẫn chưa đóng.

**Tester tiếp theo, 11/10/2026:** build21/source `ae5f965` sửa hai lỗi vùng chọn; 325ca unique324PASS/1TelexFAIL/0SKIP sau sáu benchmarkRelease. Fixtureportrait thật đã chạyPASS; native VI/EN/outputaudits có scope, bản21đã càiApplications. Không đổi phạm vi T01–T03 hoặc tự nâng nghiệm thu public. [Báo cáo tester](bao-cao/KIEM_THU_TOAN_UNG_DUNG_2026-10-11.md).

## 1. Tiếp tục dùng các công cụ hiện có

- Crop, Perspective Crop, xoay/căn thẳng, kích thước/PPI, Scan cleanup và xử lý nhiều trang.
- Điều chỉnh sáng/tương phản/bão hòa/Levels; Brush, Clone Stamp, Tẩy, Eyedropper, vùng chọn chữ nhật/elip.
- OCR tiếng Việt, Bảng ảnh, Làm mờ/che, tách nền/phông xanh/ảnh thẻ, In và xuất PDF/PNG/JPEG theo ngữ cảnh.
- Layer ảnh/chữ/hình/paint, Undo/Redo, lưu `.paxis`, recovery, Cài đặt VI/EN/tối/sáng/theo hệ thống.

Đây là các phần đã triển khai theo tiến độ hiện tại; mức độ nghiệm thu và tồn đọng vẫn theo [tiến độ](TIEN_DO_TRIEN_KHAI.md), không đồng nghĩa mọi trường hợp vận hành đã đạt.

## 2. Năm bổ sung đã chốt

| ID | Phạm vi | Giá trị công việc | Giới hạn để giữ gọn |
|---|---|---|---|
| E01 | **Vùng chọn đa giác**: bấm các điểm, đóng vùng; thay/cộng/trừ/đảo vùng chọn; làm mềm mép có giới hạn | Khoanh vùng vật hoặc vùng ảnh không hình chữ nhật; giới hạn thao tác cọ/tẩy/mặt nạ | Gom vào nhóm Vùng chọn hiện tại. Chưa Lasso tự do, Magnetic Lasso, Magic Wand hoặc Color Range. Kiểm điểm/số điểm/bitmap trước cấp phát; chọn trong canvas. |
| E02 | **Mặt nạ lớp ảnh**: hiện/ẩn bằng cọ trắng/đen, đảo, bật/tắt, xóa mặt nạ; thumbnail cạnh lớp | Sửa mép tách nền, tóc/vai ảnh thẻ và ghép ảnh có thể chỉnh lại | Một mặt nạ cho mỗi lớp ảnh; chưa mặt nạ nhóm/text/shape, clipping mask hoặc chuỗi mặt nạ. Dùng bộ cọ đang có. Preview và xuất dùng cùng mapping/alpha; chỉ cấp tài nguyên khi lớp thật sự có mặt nạ. |
| E03 | **Curves cơ bản**: đường cong RGB tổng hợp, điểm điều khiển, reset, một số preset nhẹ | Chỉnh vùng tối/trung gian/sáng của ảnh và tài liệu có kiểm soát | Một đường cong tổng hợp; chưa ba kênh màu riêng, adjustment layer riêng hoặc bộ preset thiết kế lớn. Tích hợp Thuộc tính đang có. |
| E04 | **Cân bằng trắng**: nhiệt độ màu/tint và lấy mẫu vùng trung tính | Sửa ám vàng/xanh của ảnh chụp giấy và ảnh thẻ | Người dùng xem và điều chỉnh kết quả trực tiếp; không tự đổi màu khi mở ảnh. Chưa Hue/Colorize/chỉnh màu từng dải hoặc làm đẹp khuôn mặt. |
| E05 | **Làm nét có kiểm soát**: mức độ/bán kính/ngưỡng và xem trước | Tăng độ rõ cạnh chữ/chi tiết từ dữ liệu đang có | Tái sử dụng thuật toán Unsharp hiện có ở Scan; mở luồng điều chỉnh cho lớp ảnh thường. Không thêm engine/AI upscale hoặc khẳng định phục hồi chữ/chi tiết đã mất. Không tự áp dụng chồng preset làm nét. |

Phần xem trước E03–E05 bắt buộc có so sánh Trước/Sau ở cùng zoom, vị trí và hình học. Đây là yêu cầu trải nghiệm của công cụ, không thêm một workspace so sánh riêng. Giữ nguồn ảnh nhúng và file nhập ban đầu; thao tác có thể Undo và Cancel theo hợp đồng phiên chỉnh sửa hiện tại.

Mặt nạ E02 phục vụ ghép và sửa mép ảnh thẻ. **Làm mờ/che hiện có vẫn là công cụ bảo mật**. `.paxis` giữ nguồn và thông tin chỉnh sửa; đầu ra chia sẻ bảo mật phải là ảnh/PDF đã tổng hợp phù hợp, không suy rằng ẩn nguồn bằng mặt nạ đã loại nguồn khỏi dự án.

## 3. Một cải tiến công việc trên công cụ đã có

**Q01 — Mẫu Bảng ảnh lưu trên máy:** lưu tên mẫu và cấu hình dàn trang đang hỗ trợ, gồm số ảnh/trang (1/2/4/6), chiều giấy và các tùy chọn trình bày có sẵn. Có mẫu mặc định, lưu thành mẫu mới, chọn/đổi tên/xóa mẫu của người dùng.

Mẫu chỉ lưu **cấu hình bố cục**, không lưu ảnh, đường dẫn, tên hồ sơ, nội dung tiêu đề/chú thích/ghi chú cá nhân. Khi chọn mẫu, giữ ảnh, thứ tự và nội dung đang nhập; đổi bố cục và preview. Không xây trình thiết kế mẫu tự do, không thêm khổ giấy/bộ máy dàn trang mới trong Q01. Các giá trị được kiểm tra trước khi áp dụng; dữ liệu mẫu hỏng không làm mất bản nháp Bảng ảnh.

Q01 có giá trị trực tiếp cho lập bảng ảnh thường xuyên; triển khai trong Bảng ảnh hiện tại. Không thêm một menu/form Điều tra riêng.

## 4. Các mục nằm ngoài gói này

- Gradient, Paint Bucket, Blend Modes nâng cao, Clipping Mask, Layer Styles/Drop Shadow.
- Chọn/nhóm/biến đổi nhiều lớp và hệ thống Groups; guides tùy chỉnh/căn-phân bố nhiều lớp. Bảng ảnh hiện có đảm nhiệm dàn trang trong phạm vi công việc này.
- Healing Brush, Dodge/Burn, làm đẹp da/khuôn mặt, Pen/Bézier, Warp, Liquify.
- Smart Objects, Content-Aware Fill, Generative Fill/Expand, mô hình sinh/tái tạo nội dung ảnh.
- PSD/PSB/RAW/CMYK, thư viện preset/brush/plugin lớn, cloud/tài khoản/telemetry, xuất-nhập toàn bộ cài đặt.
- Mở lại gói quản lý hồ sơ điều tra/audit/EXIF/đo đạc đã bị loại khỏi giao diện theo yêu cầu trước.

Danh sách ngoài phạm vi áp dụng cho **công việc mới**; không xóa hoặc khóa các công cụ hiện có đã được người dùng yêu cầu, ví dụ Brush/Clone Stamp. Chỉ mở rộng sau khi người dùng giao một nhu cầu cụ thể mới.

## 5. Giữ hiệu suất và dữ liệu

1. AppKit/Metal/Core Image native, offline, VI/EN; một workspace thống nhất, thông số theo công cụ. Tái sử dụng hạ tầng và thuật toán hiện có, không thêm dịch vụ hoặc mô hình dung lượng lớn.
2. Preview trực tiếp; xử lý trên worker, ưu tiên thao tác mới nhất, hoàn thiện chất lượng sau khi dừng. Không hứa tăng FPS/giảm RAM khi chưa đo; Xuất/In dùng chất lượng đầy đủ.
3. Mask/vùng chọn/cache có quota trước cấp phát. Không sao chép toàn bộ ảnh vào History cho từng điểm cọ/slider; giữ giới hạn tài liệu và History hiện hành.
4. Không đổi source ảnh chỉ vì chọn vùng, chuyển công cụ, đổi preset/mẫu hoặc theme. Dùng cùng hình học và phạm vi tác động giữa preview/Save/Open/Undo/Export/Print.
5. Nếu cần mở rộng schema `.paxis`, thiết kế đọc được file cũ, từ chối phiên bản không hỗ trợ rõ ràng; kiểm tra round-trip/migration trước khi giao. Schema 6 cho payload mới; reader 1–6. Legacy/round-trip/downgrade rejection đã kiểm.

## 6. Trình tự và điều kiện hoàn tất

| Chặng | Nội dung | Trạng thái |
|---|---|---|
| T01 | E01 + E02: nền tảng vùng chọn và mặt nạ; tích hợp cọ/tẩy, ảnh thẻ, hình học và lưu dự án | DONE triển khai/kiểm thử local |
| T02 | E03 + E04 + E05: Curves/cân bằng trắng/làm nét và so sánh Trước/Sau | DONE triển khai/kiểm thử local |
| T03 | Q01: mẫu Bảng ảnh, kiểm tra luồng Bảng ảnh → PDF/In → chia sẻ | DONE triển khai/kiểm thử local |

Mỗi chặng phải kiểm tra kết quả pixel/phạm vi vùng chọn/alpha, giữ nguồn, Undo/Cancel, lưu-mở lại và compatibility, đầu ra PNG/JPEG/PDF/In theo phạm vi bị chạm. Đối chiếu trước/sau về thời gian tương tác và bộ nhớ trên cùng fixture; kiểm native VI/EN ở kích thước cửa sổ tối thiểu và theme hiện hành. Tồn đọng như IME/Metal/QoS phải ghi trung thực, không đổi FAIL/SKIP thành PASS.

Sau triển khai và kiểm tra phù hợp, build Release và tự cập nhật `/Applications/PhotoAxis.app` theo ủy quyền thường xuyên; bảo toàn tài liệu chưa lưu, giữ bản app cũ và xác minh bản cài. Build 20 đã triển khai, kiểm Release/VI tối/EN sáng và cập nhật Applications, giữ bản 19 phục hồi. Native pointer VI polygon/mask/Curves đã kiểm; ma trận VI/EN/resize đầy đủ và máy in vật lý còn thiếu; xem báo cáo để phân biệt hai binary trước/sau sửa chiều rộng controls ẩn. Phát hành public có gate riêng, `releaseReady=false`.

Tài liệu tham khảo hành vi công cụ: [vùng chọn Photoshop](https://helpx.adobe.com/photoshop/desktop/make-selections/get-started-selections/selection-tools-overview.html), [mặt nạ lớp Photoshop](https://helpx.adobe.com/photoshop/desktop/create-masks/layer-masks/add-layer-masks.html). Việc lựa chọn phạm vi/ưu tiên PhotoAxis ở trên là quyết định cho nhu cầu nghề nghiệp của người dùng.
