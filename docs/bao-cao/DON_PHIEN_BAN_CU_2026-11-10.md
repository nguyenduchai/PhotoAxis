# Dọn phiên bản PhotoAxis local — 10/11/2026

**DONE. Chỉ giữ PhotoAxis 1.0.0 (23) tại `/Applications/PhotoAxis.app`.** Thực hiện theo yêu cầu trực tiếp “dọn sạch các phiên bản cũ, chỉ để lại 1 phiên bản chính thức mới nhất; ghi nhớ cho sau này nếu tôi build nhé”. Không build lại hoặc đổi số build trong đợt này.

## Kết quả

- Xóa **158 app phụ**: bản build cũ, QA/review, backup, bản Debug/Release trùng và một bundle build không hoàn chỉnh. Có 157 bản trong thư mục build riêng PhotoAxis và một bundle không hoàn chỉnh tại `build/DerivedData` của repo. Các bản trùng build 23 cũng bị dọn; app trong Applications được giữ nguyên.
- Xóa **41 gói cũ**: 33 DMG local, 6 gói mã nguồn `.tar.gz` và 2 ZIP website preview. Tổng regular-file payload của app/gói đã xóa là **1.292.430.246 byte** (khoảng 1,29 GB thập phân). Đây là dung lượng tệp logic; không tuyên bố số byte vật lý APFS được giải phóng.
- Các bản trong Applications, Applications của người dùng, Desktop, Downloads, hai thư mục PhotoAxisBuilds, thư mục build của repo và vị trí tạm đã kiểm không còn app PhotoAxis phụ hoặc gói cài PhotoAxis. Không có thư mục PhotoAxis trong Xcode DerivedData mặc định. Spotlight và LaunchServices đều chỉ ghi nhận `/Applications/PhotoAxis.app`.
- Không có DMG build 23 trước đợt dọn; đợt này không tạo DMG mới. Không thao tác GitHub Releases, website hoặc bản tải từ xa.

## Kiểm tra

- Trước và sau dọn: version **1.0.0**, build **23**, toàn bộ cây file/mode/symlink SHA-256 **`2d77bfa57daa07d1f1a8442d2f8d5df3c736c9ce189f9dc8d538bb232adc35ff`** khớp [receipt cài build 23](bang-chung/OPEN-FILE-20261012/local-install-receipt.json); `codesign --verify --deep --strict /Applications/PhotoAxis.app` PASS.
- Không có process PhotoAxis khi dọn; không khởi chạy/quit app, không force quit, không sửa tài liệu, recovery hoặc preferences. Mã nguồn, Git history, fixture và log/xcresult/bằng chứng kiểm thử được giữ nguyên. **41 hash** của bộ bằng chứng Mở tệp 12/10 vẫn PASS. Không chạy lại test ứng dụng vì không sửa mã nguồn hoặc payload app.
- Xóa theo danh sách đã kiểm và giới hạn trong thư mục build PhotoAxis; không xóa cả cây build hoặc tài liệu dựa trên wildcard rộng. Kiểm lại các đường dẫn sau xóa, scan app/gói và registry hệ thống.
- Các lệnh `lsregister -u` có 156 lượt trả mã khác 0 ở những bản không còn đăng ký; kiểm tra cuối registry xác nhận không còn đường dẫn PhotoAxis phụ. Một entry Debug hỏng được unregister riêng; đăng ký app chính thành công. Không reset registry toàn máy.

[Receipt/danh sách xóa và kiểm cuối](bang-chung/CLEANUP-20261110/cleanup-receipt.json). `$REPO`, `$PHOTOAXIS_BUILDS` thay đường dẫn local trong danh sách. Dữ liệu nhận diện máy và tài liệu cá nhân không được thu thập.

## Quy tắc cho lần build sau

1. Build/kiểm tra phù hợp rồi cài Release mới nhất vào Applications, bảo toàn phiên chưa lưu.
2. Có thể giữ bản phục hồi tạm khi thay thế. Chỉ xóa bản tốt cũ sau khi bản mới đã được xác minh và chạy được; khi lỗi thì giữ/khôi phục bản đang hoạt động.
3. Sau bàn giao chỉ giữ app chính mới nhất; dọn app QA/review/trung gian/trùng, backup lâu dài và gói cũ. Nếu tạo bộ cài, chỉ giữ phiên bản mới nhất cùng mã nguồn/checksum tương ứng.
4. Giữ mã nguồn, Git, tài liệu và bằng chứng. Chính sách này thay yêu cầu giữ backup lâu dài trước đây; receipt lịch sử vẫn phản ánh thời điểm kiểm, các binary/backup được dẫn có thể không còn sau 10/11/2026.

Đã cập nhật [bối cảnh chung](../prompts/BOI_CANH_CHUNG.md), [hướng dẫn build](../HUONG_DAN_BUILD.md), [tiến độ](../TIEN_DO_TRIEN_KHAI.md) và ghi chú nhớ riêng theo yêu cầu. Không thêm tác vụ xóa tự động vào app hoặc `build.sh`. **`releaseReady=false` giữ nguyên**; việc chọn một app local làm bản sử dụng chính không thay nghiệm thu public/Developer ID/notarization.
