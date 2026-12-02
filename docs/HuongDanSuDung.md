# Hướng dẫn sử dụng ViePhoto

Hướng dẫn cho ViePhoto 1.0.0 (build 32). Tất cả xử lý chạy trên máy, không cần tài khoản hay mạng.

- [1. Bắt đầu](#1-bắt-đầu)
- [2. Công cụ](#2-công-cụ)
- [3. Lớp và mặt nạ](#3-lớp-và-mặt-nạ)
- [4. Điều chỉnh ảnh](#4-điều-chỉnh-ảnh)
- [5. Tiện ích](#5-tiện-ích)
- [6. Lưu, xuất và in](#6-lưu-xuất-và-in)
- [7. Cài đặt](#7-cài-đặt)
- [8. Tương thích và quyền riêng tư](#8-tương-thích-và-quyền-riêng-tư)

## 1. Bắt đầu

**Trang chủ** hiện khi chưa mở tài liệu:

- **Tạo nhanh** theo cỡ có sẵn: Vuông, Ngang 16:9, Dọc 9:16, A4 300 PPI hoặc Tùy chỉnh (cỡ, PPI, nền).
- **Gần đây**: ảnh và dự án đã mở hoặc lưu, có ảnh thu nhỏ; **Xóa danh sách** để làm trống.
- **Tiện ích**: lối vào nhanh OCR tiếng Việt, Bảng ảnh, Làm mờ/che, Ảnh thẻ.
- Mở tệp bằng **⌘O**, kéo thả ảnh vào cửa sổ hoặc **dán từ bộ nhớ tạm**. Định dạng mở được: PNG, JPEG, HEIC, HEIF, `.viephoto` và `.paxis` cũ.

**Không gian làm việc:**

- Bên trái là thanh công cụ; ở giữa là canvas với thước, mỗi tài liệu một tab.
- Bên phải là bảng có các trang **Chỉnh sửa · OCR tiếng Việt · Bảng ảnh · Làm mờ/che · Ảnh thẻ**. Trang Chỉnh sửa có **Thuộc tính** của lớp đang chọn, bên dưới là **Lớp** và **Lịch sử**.
- Nút **»** thu gọn bảng phải; mở lại bằng nút mũi tên ở cạnh phải hoặc menu Xem. Kéo đường chia để đổi độ rộng.
- **Bàn tay (H)**, **Thu phóng (Z)**; giữ Space để tạm dùng Bàn tay, cuộn để di chuyển, chụm hai ngón để phóng. Ô zoom nhận 5–1600%.

## 2. Công cụ

### Di chuyển và căn (V)

- Kéo để di chuyển lớp; phím mũi tên dịch 1 px, Shift + mũi tên 10 px.
- **⌘T** mở biến đổi: X/Y/W/H, góc xoay, giữ tỷ lệ, lật. Return chốt, Escape hủy.
- Bật **Đường căn** để bắt cạnh/tâm lớp vào cạnh/tâm canvas; giữ Option để di chuyển tự do. Menu **Căn theo canvas** có Trái/Phải/Trên/Dưới; nút **Căn giữa** đưa lớp về tâm.
- Khi thanh tùy chọn thiếu chỗ, dùng nút **…** để thấy các lựa chọn còn lại. Chưa hỗ trợ chọn nhiều lớp cùng lúc.

### Vùng chọn (M, Shift+M, L)

- **M** chữ nhật, **Shift+M** elip, **L** đa giác. Giữ Shift khi kéo để có hình vuông/tròn.
- Đa giác: bấm từng đỉnh; bấm lại điểm đầu hoặc **Enter** để đóng. **Esc** hủy đa giác đang nhập; khi không còn thao tác, **Esc** bỏ vùng chọn. **⌘D** bỏ vùng chọn.
- Thanh tùy chọn có **Thay vùng / Cộng vùng / Trừ vùng**, **Mềm mép 0–50 px**, **Đảo vùng**, **Bỏ chọn**.
- Cọ, Tẩy và Clone chỉ tác động bên trong vùng chọn. Nét đã chốt vẫn đúng giới hạn sau khi bỏ chọn.
- Vùng chọn thuộc từng tab, không lưu vào dự án. Đổi kích thước canvas sẽ xóa vùng chọn. Giới hạn: 256 đỉnh mỗi đa giác, 32 thành phần, 1.024 đỉnh mỗi vùng.

### Cắt xén (C) và cắt xén phối cảnh (Shift+C)

- **Cắt xén**: kéo góc/cạnh, chọn tỷ lệ hoặc nhập W×H. Ô xem kết quả tự cập nhật; Return/Áp dụng chốt một bước Hoàn tác.
- **Cắt xén phối cảnh**: kéo bốn góc quanh vùng cần nắn; ô **Xem trực tiếp** hiện khi tứ giác hợp lệ. Có Tự động/Tỷ lệ/W×H, lưới, Đặt lại.
- **Ảnh → Kích thước ảnh…**, **Kích thước canvas…**, xoay và lật cũng xem trước ngay khi nhập số. Tham số sai khóa nút Áp dụng.

### Cọ (B), Tẩy (E) và Đóng dấu sao chép (S)

- **Cọ**: chọn màu, chỉnh **Cỡ / Cứng / Đậm**; phím `[` / `]` giảm/tăng cỡ. Thả chuột chốt một bước Hoàn tác; Escape hủy nét đang kéo.
- Nét vẽ nằm trên **lớp vẽ** riêng: chọn lớp vẽ để vẽ tiếp; chọn lớp ảnh/chữ/hình thì app tạo lớp vẽ mới phía trên.
- **Tẩy** xóa nét trên lớp vẽ, để lộ lớp bên dưới; ảnh nguồn không đổi. Chỉ tẩy được lớp vẽ đang hiện, không khóa, chưa bị di chuyển/biến đổi. Tooltip ở thanh tùy chọn giải thích khi không tẩy được.
- **Đóng dấu sao chép**: **giữ Option và bấm** vào điểm nguồn (hoặc bấm rồi **Option-Return**), sau đó kéo ở vùng đích. Bật **Liên tục** để các nét giữ cùng độ lệch nguồn/đích. Mẫu lấy từ ảnh đang thấy tại lúc lấy; sửa ảnh xong muốn cập nhật thì lấy mẫu lại.
- Giới hạn: dùng chuột, chưa hỗ trợ lực nhấn bút. Mỗi nét tối đa 4.096 điểm.

### Màu, chữ và hình

- **Lấy mẫu màu (I)**: chọn vùng lấy mẫu 1×1, 3×3 hoặc 5×5 rồi bấm vào ảnh. Ô nhỏ trong bảng Màu là tám màu gần đây.
- **D** đặt màu đen/trắng, **X** đổi hai màu.
- **Văn bản (T)**: bấm để thêm chữ; bấm đúp hoặc nút **Sửa văn bản** trong Thuộc tính để sửa.
- **Hình**: chữ nhật, elip, đường thẳng; sửa màu tô/viền trong Thuộc tính.

## 3. Lớp và mặt nạ

- Bảng **Lớp**: chọn, đổi tên (bấm đúp), ẩn/hiện, khóa, độ mờ, đưa lên/xuống, nhân bản (**⌘J**), xóa.
- **Lịch sử**: mỗi thao tác đã chốt là một bước; **⌘Z** hoàn tác, **⇧⌘Z** làm lại. Chọn một bước cũ rồi sửa sẽ bỏ các bước sau. Lịch sử không được lưu khi đóng tài liệu.

**Mặt nạ lớp ảnh:**

1. Chọn lớp ảnh → **Thuộc tính → Mặt nạ lớp ảnh → Thêm mặt nạ trắng**. App chuyển sang Cọ màu đen.
2. Khi **Vẽ trên mặt nạ** bật: cọ đen ẩn, cọ trắng hiện lại, Tẩy cũng hiện lại.
3. Nhóm Mặt nạ có **Đảo / Bật–tắt / Xóa**. Thumbnail mặt nạ trong bảng Lớp bấm được để chọn đích vẽ.

Mỗi lớp ảnh có một mặt nạ; mặt nạ đi theo cắt xén và biến đổi, ảnh gốc giữ nguyên. Cọ trắng chỉ hiện lại dữ liệu có trong nguồn của chính lớp đó. Muốn lấy lại tóc/vai từ ảnh gốc sau khi tách nền: bật lớp gốc, đưa lên trên lớp kết quả, thêm mặt nạ rồi **Đảo** thành đen, sau đó tô **cọ trắng** ở chỗ cần phục hồi.

## 4. Điều chỉnh ảnh

Chọn lớp ảnh → **Thuộc tính**, cuộn bảng khi cần. Kéo thanh trượt để xem ngay, thả chuột chốt một bước Hoàn tác; nhập số rồi Return để chốt, Escape để hủy.

| Nhóm | Điều chỉnh |
|---|---|
| Ánh sáng & màu | Phơi sáng −4…+4 EV; Độ sáng, Tương phản, Bão hòa −100…+100% |
| Cân bằng trắng | **Nhiệt độ màu** (âm lạnh, dương ấm) và **Sắc xanh/lục**, thang −100…100 |
| Levels | Điểm đen / Trung gian / Điểm trắng; histogram là độ sáng của ảnh nguồn |
| Đường cong | Đường cong RGB tổng hợp với 5 điểm (0/25/50/75/100%); có Đặt lại, Tương phản nhẹ, Sáng trung gian |
| Chi tiết | **Mức làm nét** 0–200%, bán kính cố định 1 px |

- Bỏ dấu **Điều chỉnh ảnh** để tạm tắt cả nhóm; **Đặt lại** đưa về mặc định.
- **Xem trước điều chỉnh (Trước)** so sánh với ảnh chưa chỉnh ở cùng mức zoom. Đây chỉ là chế độ xem; lưu, xuất và in luôn dùng bản đã chỉnh.
- Làm nét không khôi phục được chi tiết đã mất.

## 5. Tiện ích

### OCR tiếng Việt

1. Mở ảnh, chốt hoặc hủy chỉnh sửa đang dở, chọn trang **OCR tiếng Việt**.
2. Mặc định đọc toàn bộ canvas. Muốn đọc một đoạn, chọn **Chọn vùng đọc chữ** và kéo khung; **Đọc toàn ảnh** bỏ khung.
3. Bấm **Nhận dạng chữ**. Kết quả sửa được trực tiếp; kiểm tra dấu, số và xuống dòng.
4. **Sao chép** hoặc **Lưu TXT…** (UTF-8). Kết quả chỉ giữ trong phiên làm việc.

OCR dùng Vision của macOS trên máy; chất lượng và tốc độ phụ thuộc phiên bản macOS. **Hủy nhận dạng** để tiếp tục làm việc.

### Bảng ảnh

1. Chọn **Bảng ảnh**. **Thêm ảnh đang mở** lấy canvas đã chốt; **Thêm tệp ảnh…** chọn nhiều PNG/JPEG/HEIC/HEIF.
2. Chọn ảnh để nhập chú thích; **Lên / Xuống / Bỏ ảnh** để sắp xếp.
3. Nhập **Tiêu đề** và **Ghi chú chung**; chọn **1, 2, 4 hoặc 6 ảnh mỗi trang**, A4 **Dọc / Ngang**. Ảnh giữ tỷ lệ, không bị cắt.
4. **Lưu bố cục thành mẫu…** (tối đa 20 mẫu) để dùng lại số ảnh/trang và chiều giấy. Mẫu không lưu ảnh hay chữ.
5. **Xuất toàn bộ PDF…**, **Xuất trang này PNG…** (300 PPI) hoặc **In bảng ảnh…**.

Tên tệp chỉ được in khi bật **In tên tệp dưới ảnh**. Tối đa 100 ảnh; bảng ảnh chỉ tồn tại trong phiên làm việc. Ảnh đã thêm là bản chụp lúc thêm: sửa ảnh sau đó thì bỏ và thêm lại.

### Làm mờ/che

1. Mở ảnh, chọn **Làm mờ/che**, kéo trên ảnh để thêm vùng chữ nhật (tối đa 20 vùng mỗi lần).
2. Chọn **Che đen**, **Làm mờ** hoặc **Khảm ô vuông**; chỉnh mức độ, kết quả cập nhật ngay. Che đen phù hợp nhất cho chữ cần giữ kín.
3. **Gợi ý vùng gương mặt** đề xuất khung bằng Vision trên máy; luôn tự kiểm tra và bổ sung.
4. **Chốt làm mờ/che** thêm các lớp che đã khóa, gộp thành một bước Hoàn tác.

> [!WARNING]
> Không gửi tệp `.viephoto` như bản đã che: dự án vẫn giữ ảnh nguồn. Hãy **Xuất** PNG/JPEG/PDF và kiểm tra chính tệp xuất trước khi gửi. Làm mờ nhẹ không bảo đảm thông tin không đọc được.

### Ảnh thẻ và tách nền

1. Chọn lớp ảnh, mở trang **Ảnh thẻ** hoặc **Ảnh → Tách nền / Ảnh thẻ…**.
2. Chọn **Tự động** (Vision tách chủ thể), **Phông xanh lá**, **Phông xanh dương**, hoặc bấm lên phông trong ảnh **Gốc** để lấy mẫu màu phông.
3. Chọn nền **Xanh ảnh thẻ**, **Trắng**, **Trong suốt** hoặc **Màu tùy chọn**; chỉnh **Ngưỡng loại phông**, **Độ mềm mép**, **Giảm viền xanh ở mép**.
4. **Chốt tách nền vào lớp** để đưa kết quả vào lớp mới (lớp gốc được ẩn), hoặc chọn **3×4 cm** / **4×6 cm** rồi **Tạo tài liệu ảnh thẻ mới** đúng số pixel ở 300 PPI.

Kiểm tra tóc, kính, tai, cổ và quần áo trước khi chốt. Xuất PNG để giữ nền trong suốt; JPEG không có alpha.

### Xử lý bản scan

1. Chọn lớp ảnh, vào **Ảnh → Xử lý bản scan…**.
2. **Phát hiện trang** tìm bốn góc; nếu sai, dùng Cắt xén phối cảnh đặt góc thủ công rồi mở lại.
3. **Căn thẳng chữ** tự tìm góc, hoặc nhập trong ±15°.
4. Chọn **Màu / Thang xám / Đen trắng**; chỉnh làm trắng giấy, giảm nhiễu, độ nét, ngưỡng.
5. **Cong ngang / Cong dọc** nắn dòng chữ cong của trang sách.
6. Chọn khổ Gốc/A4 dọc/A4 ngang/Letter hoặc pixel tự nhập, PPI 36–1200, rồi **Áp dụng**.

Kết quả tự cập nhật; một lần Áp dụng là một bước Hoàn tác. Dự án giữ nguồn và tham số để chỉnh lại. Mỗi lần xử lý một trang; ghép nhiều trang bằng Bảng ảnh.

## 6. Lưu, xuất và in

### Lưu

| Tài liệu đang mở | Lưu (⌘S) | Lưu thành… (⇧⌘S) mặc định |
|---|---|---|
| PNG | Ghi lại cùng tệp, giữ trong suốt | PNG |
| JPEG | Ghi lại cùng tệp | JPEG |
| HEIC/HEIF | Ghi lại bằng bộ mã hóa HEIC | HEIC |
| `.viephoto` | Ghi lại dự án, giữ lớp và chỉnh sửa | `.viephoto` |
| Ảnh dán từ bộ nhớ tạm | Chọn tên và nơi lưu lần đầu | PNG |
| Tài liệu mới | Chọn tên và nơi lưu lần đầu | `.viephoto` |

> [!IMPORTANT]
> **⌘S trên ảnh đã chỉnh sẽ ghi đè ảnh đang mở.** Muốn giữ bản gốc, dùng **Lưu thành…** trước. Muốn giữ lớp, mặt nạ và tham số để sửa tiếp, lưu dạng `.viephoto`.

- Lưu qua tệp tạm rồi thay thế; lỗi giữa chừng không làm hỏng tệp cũ. App từ chối ghi đè nếu tệp bị thay đổi bởi chương trình khác.
- JPEG/HEIC dùng chất lượng mặc định trong **Cài đặt → Xuất & In** (90%). Đầu ra là sRGB 8-bit, không sao chép GPS/EXIF nguồn.
- App tự lưu bản khôi phục định kỳ và đề nghị khôi phục khi mở lại sau sự cố.

### Xuất

- **Tệp → Xuất ảnh…** (**⌥⇧⌘S**): PNG, JPEG hoặc HEIC, làm phẳng các lớp đang hiện.
- **Xuất nhanh** ở góc phải thanh trên: JPEG cho web (cạnh tối đa 2048 px, chất lượng 85%, nền trắng), PNG gốc, PNG in 300 PPI.

### In (⌘P)

1. Chọn **Khổ giấy** và **Chiều giấy**; preview tự đổi.
2. **Vừa vùng in** cho ảnh thường, **Kích thước thực (PPI)** để giữ đúng cm, hoặc **Chiều rộng tùy chọn**.
3. **Ảnh trên trang**, **Lề tối thiểu**, **Khoảng cách**, **Dấu cắt** để xếp nhiều ảnh thẻ trên một tờ.
4. **Lưu PDF…** hoặc **Chọn máy in…**. Giữ **1 trang/tờ** và **100%** trong hộp thoại macOS.

Ảnh thẻ 3×4/4×6 tự chọn Kích thước thực. Khi in PDF bằng phần mềm khác, chọn 100%/Actual Size. App cảnh báo khi PPI hiệu dụng dưới 150. Nên in thử và đo một tờ trước khi in số lượng lớn.

## 7. Cài đặt

Mở bằng **⌘,**. Ô tìm kiếm nhận tiếng Việt có hoặc không dấu và tiếng Anh. **Đặt lại nhóm hiện tại** chỉ khôi phục nhóm đang xem.

| Nhóm | Tùy chọn |
|---|---|
| Giao diện | Theo hệ thống / Tối / Sáng; ngôn ngữ Theo hệ thống / Tiếng Việt / English (cần mở lại app); gợi ý công cụ |
| Không gian | Độ rộng bảng 260–420 pt, công cụ một/hai cột, thước px/mm/cm/in, nền vùng ảnh, lưới trong suốt |
| Công cụ | Vòng kích thước cọ; cỡ cọ, độ cứng, độ đậm mặc định; Clone giữ độ lệch |
| Tệp & Phục hồi | Chu kỳ bản khôi phục 10/30/60 giây; zoom ban đầu Vừa cửa sổ / 100% |
| Xuất & In | Định dạng PNG/JPEG và chất lượng JPEG 1–100 mặc định; giấy A4/Letter/4×6 inch, chiều giấy, lề, khoảng cách |
| Phím tắt | Tra cứu phím tắt lấy từ menu, tìm theo tên thao tác |

## 8. Tương thích và quyền riêng tư

- Dự án `.viephoto` là tệp ZIP chứa ảnh nguồn nhúng và các lớp; mô tả định dạng tại [DINH_DANG_PAXIS.md](DINH_DANG_PAXIS.md). Tệp `.paxis` từ thời PhotoAxis vẫn mở và lưu được.
- Dự án dùng tính năng mới (mặt nạ, đường cong, scan…) có thể không mở được trên bản ViePhoto cũ hơn.
- `.viephoto` giữ nguyên byte ảnh nguồn, kể cả GPS và phần đã cắt. Khi chia sẻ, hãy gửi ảnh hoặc PDF đã xuất, không gửi dự án.
- App không có tài khoản, không gửi ảnh lên mạng, không có telemetry; OCR, tách nền và gợi ý gương mặt dùng Vision trên máy.
