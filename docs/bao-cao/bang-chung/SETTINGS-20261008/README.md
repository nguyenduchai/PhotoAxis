# Bằng chứng Cài đặt và nền mở đầu — build 19

Source sản phẩm `0323f00`. Bản Release final có UUID `C14CC4A2-42B8-31BC-982A-68B2BD6AF47E`, được cài và mở lại trong Applications. Báo cáo: [Cài đặt và nền mở đầu](../../CAI_DAT_NEN_MO_DAU_2026-10-08.md).

- `full.log` / `test-case-inventory.json`: 303 ca duy nhất, 295 PASS / 1 FAIL / 7 SKIP. Full log ở trước sửa vẽ UI/lọc phím tắt cuối; không chứng nhận full xanh.
- `layout-regression.log`: 29/29 PASS sau sửa cuối. `release.log`: final Release BUILD SUCCEEDED. `policy.log`:18/18 PASS.
- `settings-dark.png`, `settings-en-light.png`: cửa sổ Cài đặt native của QA copies final VI/EN. `welcome-dark.png` / `welcome-light.png`: welcome native tối/sáng. Artwork không đổi giữa các sửa drawing Settings.
- `workspace/tools/files/output/performance/shortcutPage.ax.txt`: kiểm tra các nhóm trên final VI; `output-dark.png` và `shortcutPage-dark.png` minh họa nội dung cuộn.
- `search-recovery.ax.txt`, `search-english.ax.txt`: tìm không dấu/English. Search VI và `print-defaults.ax.txt` đã lấy lại bản AX đầy đủ trên final Release; print dialog sau mở lại app nhận giấy ngang/lề18. Lề99 bị từ chối trong lượt native QA trước sửa vẽ UI (validation không đổi).
- `safe-before-install.ax.txt`: app chính chưa mở tài liệu trước cập nhật. `installed-settings.ax.txt`, `installed-settings.png`, `installed-welcome.png`: bản đang cài (19), theme Theo hệ thống, đã khởi chạy lại. `local-install-receipt.json`: backup và đối chiếu bundle/binary/signature.

QA dùng bundle ID riêng `local.photoaxis.qa.settings19.vi/en`, recovery/prefs riêng, fixture `Fixtures/P02/grid-corners.png`; không gửi job in giấy và không dùng tài liệu cá nhân. Không chạy VoiceOver/hardware IME trong chặng này. Gate public giữ false; DMG build18 không chứa thay đổi build19.
