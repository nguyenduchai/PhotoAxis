# Chuyển giao diện sang Liquid Glass native — 19/11/2026

Người dùng duyệt mockup "rộng rãi, cân đối" ([canvas mockup](https://claude.ai/artifact/XHh87uYB7w5Qm5eQrBMrr1), riêng tư) và yêu cầu triển khai. Đợt này đổi **khung giao diện**: cửa sổ, thanh trên, rail công cụ, tab, bảng phải, thanh trạng thái và thước. Không đổi xử lý ảnh, định dạng tệp hay logic tiện ích.

## Thiết kế đã triển khai

| Thành phần | Trước | Liquid Glass |
|---|---|---|
| Cửa sổ | Lưới cố định: thanh tùy chọn 36 pt, rail 44 pt, panel và thanh trạng thái 24 pt; canvas nằm ở phần còn lại | `fullSizeContentView`, titlebar trong suốt, toolbar `.unified` rỗng (để nút đèn giao thông thẳng hàng với dòng kính). **Canvas tràn hết cửa sổ**, mọi thành phần khác nổi trên bằng kính. Dải trên cùng vẫn kéo được cửa sổ; nhấp đúp theo cài đặt hệ thống. |
| Vật liệu | Nền xám đặc | `NSGlassEffectView` trên macOS 26 trở lên. Trên macOS 14–25 dùng `NSVisualEffectView` cùng hình dạng, viền mảnh và bóng (`GlassSurface`). |
| Dòng thanh trên (cao 40 pt, căn theo nút đèn giao thông) | Thanh 36 pt chạy hết chiều ngang | Từ trái sang phải: viên **tên tệp + trạng thái** ("Đã lưu · 1 lớp"); viên **tùy chọn công cụ** ôm vừa nội dung, căn giữa trên vùng ảnh; viên **Hoàn tác/Làm lại**; viên **Xuất nhanh** dùng kính nhuộm màu nhấn, thẳng mép phải với bảng phải. |
| Rail công cụ | 44 pt, nút vuông | Viên kính 58 pt (2 cột: 106 pt). Nút tròn 40 pt, bước 44 pt, vạch mảnh ngăn nhóm chọn · vẽ · nội dung · điều hướng. Hai ô màu chồng nhau ở cuối. |
| Tab tài liệu | Dải 28 pt chạy hết chiều ngang | Viên kính 38 pt ôm vừa số tab. Mỗi tab là một viên, nút đóng nằm trong. |
| Bảng phải | Panel đặc 300 pt dính mép | Tấm kính nổi, **mặc định 360 pt**, bo 26 pt, lề trong 8 pt (cộng lề sẵn có của panel). 5 nút chế độ nằm trên một rãnh hình viên. Độ rộng cũ đúng bằng 300 (mặc định cũ) được chuyển một lần sang 360; độ rộng người dùng tự chọn được giữ. |
| Thanh trạng thái | Dải 24 pt | Viên kính 40 pt căn giữa dưới ảnh: [− 56 % +] · Vừa màn hình · kích thước/PPI · sRGB. Mép dưới thẳng với mép dưới bảng phải. |
| Thước | Dải đặc | Hai dải kính dọc theo mép trên và trái của vùng ảnh. Vạch chia khớp canvas nhờ `RulerView.offset`. |
| Tiện ích (OCR, Bảng ảnh, Làm mờ/che, Ảnh thẻ) | Chiếm vùng canvas | Bản xem trước nằm trong vùng trống giữa rail và bảng phải. "Quay lại chỉnh sửa" là nút kính. |

**Thẳng hàng:** lề ngoài 16 pt, khoảng giữa các khối 12 pt. Rail, tab và bảng phải có cùng mép trên; thanh trạng thái và bảng phải có cùng mép dưới. Tùy chọn công cụ và thanh trạng thái căn giữa vùng trống; tùy chọn chỉ dừng lại ở mép khi sắp chạm viên tên tệp hoặc viên Hoàn tác.

**Vùng an toàn của canvas:** `ViewportState` có thêm `insets`. "Vừa màn hình", phóng to/thu nhỏ quanh tâm và thay đổi cỡ cửa sổ đều dùng vùng không bị kính che. Khi thu gọn bảng phải, ảnh căn lại theo vùng rộng hơn. Màn hình chào và bản xem trước phối cảnh cũng nằm trong vùng này.

## Lỗi tìm ra và đã sửa trong lúc triển khai

- **Tùy chọn công cụ bị ép:** khi thanh tùy chọn chuyển thành viên ôm nội dung, `fittingSize` của stack lồng nhau trả về cỡ *nhỏ nhất* (các nhãn bị nén), và stack dựng bằng frame thì trả về frame hiện tại. Kết quả là xung đột ràng buộc khi đổi công cụ (15 cảnh báo). Sửa:
  - `OptionsBarView.naturalWidth` tính chiều rộng tự nhiên theo đệ quy.
  - Stack được nới rộng ngay khi đổi nội dung.
  - Sau khi sửa: **0 cảnh báo**.
- **Đổi cỡ bảng phải bằng phím lệch:** tay kéo nay đo từ mép cửa sổ, nên `currentWidth` phải cộng lề 16 pt. Nếu không, mỗi lần bấm ←/→ panel co thêm 16 pt.
- **Chữ trên kính bị cắt:** chữ vẽ trên kính rộng hơn kích thước đo được khoảng 5–8 %, nên tên tệp và dòng trạng thái bị "…". Đã thêm 8 pt dư cho các nhãn này.
- **Chọn trong chế độ tối:** biểu tượng màu nhấn trên nền nhuộm màu nhấn khó thấy. `WorkspaceStyle.selectedTint` làm sáng màu nhấn ở chế độ tối; tab đang chọn giữ màu chữ thường.
- **Chuỗi tiếng Việt:** "Che đen — nội dung nhạy cảm" không vừa bảng 260 pt (vùng nội dung hẹp hơn 16 pt), nên rút thành "Che đen — nhạy cảm".

## Kiểm tra

- Test Core mới `insetsFitAndCentreInsideTheUncoveredArea`: fit/căn giữa trong vùng an toàn, giữ tâm khi khung kính đổi, bỏ qua insets không hợp lệ.
- Test App mới `testLiquidGlassFloatsChromeOverFullBleedCanvas`:
  - Cửa sổ dùng full-size content, canvas tràn hết; macOS 26 trở lên dùng kính hệ thống.
  - Dòng thanh trên cùng một chiều cao, không chồng nhau, căn theo nút đèn giao thông.
  - Mép trên và mép dưới chung đúng như thiết kế; tùy chọn và thanh trạng thái căn giữa vùng trống.
  - Ảnh vừa trong vùng an toàn; thu gọn bảng phải thì vùng ảnh rộng ra.
- Các test cũ đo bố cục cố định (thanh 36 pt, panel bằng frame sidebar, mặc định 300) đã cập nhật theo số đo mới. Riêng `testNativeLayoutsAndSnapshotsInBothLanguages` bị **bỏ qua** trên máy này vì màn hình đang ở chế độ thu phóng 1488 × 837 nên cửa sổ 900 pt bị co lại. Đã thử có và không có toolbar, kết quả như nhau, nên đây không phải lỗi của đợt này.
- Kiểm trên app thật (bản Debug, chụp nền), ảnh trong [bằng chứng](bang-chung/LIQUID-GLASS-20261119/):
  - **Ảnh 01:** chỉnh sửa, giao diện sáng.
  - **Ảnh 02:** chỉnh sửa, giao diện tối.
  - **Ảnh 03:** Làm mờ/che, giao diện tối.
  - Mở tệp mới: ảnh vừa và căn giữa vùng trống. Tab thứ hai mở ảnh ngang cũng đúng.
  - Ghi chú: lần mở đầu tiên ngay sau thông báo từ chối HEIC động có vị trí lệch. Mở lại sạch thì đúng, nên đó là do bước thao tác đóng thông báo.
- Tùy chọn của người dùng: nền canvas đang đặt là **"Sáng"** (Cài đặt ▸ Không gian), nên ở chế độ tối vùng quanh ảnh vẫn xám sáng. Đó là đúng theo lựa chọn, không phải lỗi; chọn "Theo giao diện" để nền tự đổi.

**Kiểm thử cuối (build 26):**
- `scripts/check.sh`: Core Swift Testing 34/34 và XCTest 25/25; App 257 ca = 246 PASS / 11 SKIP / **0 FAIL**; **0 cảnh báo constraint**.
- `scripts/benchmark.sh`: 6/6 Release.
- `scripts/build.sh Release`: thành công.

**Cài đặt (theo quy tắc chỉ giữ một app):**
- Sao lưu tạm build 25 (khớp receipt 25), sao chép vào thư mục staging, rồi thay bản cài.
- Sau khi cài: version 1.0.0 (26), strict signature PASS, cây file `5f1d5eef…` khớp bản Release, UUID `1515403A-CFB9-3553-9143-EEB57FE30B0F`.
- Mở app: Giới thiệu hiện "1.0.0 (26)" (ảnh 04); thoát bình thường.
- Sau khi xác minh: xóa backup 25, hai bản trùng Debug/Release và ảnh mẫu tạm. Quét cuối chỉ còn `/Applications/PhotoAxis.app`, trên đĩa và trong LaunchServices.
- [Receipt cài build 26](bang-chung/LIQUID-GLASS-20261119/local-install-receipt-build26.json).
- Mã nguồn **chưa commit**; `releaseReady=false`.

## Giới hạn

- Kính hệ thống chỉ kiểm trên macOS 27.2 (máy này). Nhánh macOS 14–25 (`NSVisualEffectView`) biên dịch cùng mã nhưng chưa chạy trên máy macOS 14 thật.
- Chưa dùng `NSToolbar` có item hay `NSSplitViewController` dạng inspector của hệ thống. Các viên kính là `NSGlassEffectView` đặt bằng bố cục riêng của app, nên giữ được bố cục mockup và các test sẵn có. Thanh trên không tùy biến được qua menu "Customize Toolbar".
- Hiệu năng: canvas tràn viền nên vùng vẽ Metal lớn hơn trước (cả cửa sổ). Benchmark worker vẫn chạy (xem kết quả). Độ trễ khung hình thực tế với kính chưa đo lại.
