# Bằng chứng P12 runtime — 06/10/2026

Báo cáo [P12_RUNTIME_2026-10-06.md](../../P12_RUNTIME_2026-10-06.md). DONE phần local, P12/R02 BLOCKED_EXTERNAL. Test/tooling commit 4da0a0b; production build 12/source 83bf7fb không đổi; ReleaseUUID/SHA giữ nguyên. QA executable signature khác do bundle ID riêng, machine-code text/UUID/Core khớp. `build-manifest.json` phân biệt provenance app và test.

- `test-summary.json`/`debug-test.log`:258total/251 PASS/1knownTelexFAIL/6 SKIP. Script exit 65 vẫn giữ bundle locator.
- `benchmark-summary.json`/`benchmark.log`:6 PASS/0 FAIL/0 SKIP. `benchmark-provenance.json` ghi scope/host/fixture/conditions; 6 file JSON gốc giữ sample đầy đủ.
- `native-presentation.json`:148unique frames/5runs,51,50–55,55 FPS,p9539,41 ms trong floating hosted probe. `native-presentation-first-visible.json`:144 frames/50,80–53,53 FPS,p9547,10 ms. Không physical pointer/normal-window continuous/target qualification.
- `diagnostic-attempts.json`,3rawfailedJSON và logs giữ lỗi warmup/occlusion. Zero-frame old observation là transcription vì rawJSON bị ghi đè; không trình bày như file raw còn nguyên.
- `native-qa.json`,3PNG/AX và `native-output-audit.json`:native VIopen/pan/cancel/clipboard/SaveAs/WebJPEG/reopen11 layers; source byte-identical, CRC/model/JPEGICC/EXIFPPI PASS. Không IME/fullA39/ENrerun/native latency trace.
- `audit-native.py`:read-only Python ZIP/model/JPEG-segment/EXIF/ICC parser + sips metadata; chạy với thư mục `QA/outputs` bên ngoài repo, được ghi trong manifest/report.
- `input-source-observation.json`:ABC selected; Telex/VNI enabled, active Vietnamese source trong editor chưa xác nhận.
- `policy.log`:18 PASS,2newcase. Project/localization/Release/codesign PASS; Metal/QoS warnings còn.

Chỉ dùng fixture tổng hợp. Logs bỏ đường dẫn cá nhân/device ID; `.xcresult`/app/bộ cài lớn nằm ngoài Git. `build-manifest.json.evidenceSHA256` kiểm file evidence; manifest không tự băm chính mình. Các gate phát hành giữ nguyên `releaseReady=false`.
