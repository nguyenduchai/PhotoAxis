# Bằng chứng gói thiết yếu — 10–11/10/2026

Bản cuối nằm trong [FINAL-20261011](FINAL-20261011/README.md), source `56c1997`, PhotoAxis1.0.0(20). Full Debug315 PASS/1 FAIL/7 SKIP +6 benchmark Release PASS → inventory duy nhất321 PASS/1 FAIL/1 SKIP. T01–T03 DONE local, publicReady=false.

Thư mục gốc lưu nguồn triển khai `3bd8ecf`, UUID `6ABFF239-FB30-3E74-926B-D7C01402DBB9`, kiểm native VI dark/EN light/preset/PDF trước sửa width của hidden Options. Không đồng nhất các screenshot/PDF cũ với final UUID. Final sửa bố cục, giữ Core framework byte-identical; full suite/benchmark được chạy lại, native pointer/reopen/install cuối được ghi riêng.

- [Báo cáo đầy đủ](../../CONG_CU_THIET_YEU_2026-10-10.md).
- [Manifest ban đầu](build-manifest.json), [native scope ban đầu](native-qa.json), [audit dự án/PDF](native-output-audit.json).
- [Dự án synthetic đã lưu](native-essential.paxis), [PDF Bảng ảnh synthetic](native-sheet.pdf), [render trang đã xem](native-sheet-page.png).
- [Checksum toàn bộ tập bằng chứng](checksums.json). Manifest có snapshot evidenceSHA256 tại thời điểm thu thập; checksums.json ghi tập bàn giao cuối, gồm file bổ sung sau snapshot.

Không có tài liệu/ảnh cá nhân; dùng grid-corners tự tạo. Không chứa app, DMG, certificate/token hoặc recovery. `$BUILD_ROOT` trong logs/receipts = `~/Library/Developer/PhotoAxisBuilds/83990cd22abb`; `$REPO` = checkout, `$HOME` = home. Các `.xcresult` lớn giữ ngoài repo tại `$BUILD_ROOT/test-results`, đường dẫn cụ thể ở manifest và log.

Kết quả FAIL/SKIP và cảnh báo của binary trước sửa được giữ nguyên. Native coordinate actions ngày10/10 từng bị -10005; ngày11/10 đã kiểm được polygon/mask/Curve pointer VI ở final, chưa thay full ma trận/máy đích/ký/cài sạch. [Known issues](../../../KNOWN_ISSUES.md).
