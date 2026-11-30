# Bản cuối — PhotoAxis 1.0.0 (20), 11/10/2026

Source `56c1997`, UUID `0CC24969-CF13-3D55-83BF-694DE164F3B1`. Build Release, local strict ad-hoc signature và Applications payload match PASS; app đã mở, Settingsbuild20/systemtheme/VI/cm giữ đúng. `publicReady=false`.

| Bằng chứng | Phạm vi |
|---|---|
| [build-manifest.json](build-manifest.json), binary-verification.log | Input fingerprint, production Release UUID/hash/minOS/arch/signature, QA-copy UUID/Core parity |
| [test-summary.json](test-summary.json), debug-test.log | Full Debug323:315 PASS/1 FAIL/7 SKIP; không còn constraint warning |
| [inventory-summary.json](inventory-summary.json), [test-case-inventory.json](test-case-inventory.json) | 323 ca duy nhất321 PASS/1 FAIL/1 SKIP, sáu benchmark thay Debug SKIP, không cộng rerun |
| release-benchmark.log, benchmark-*.json | Sáu Release opt-in PASS, số đo thực/scope, synthetic worker/hosted MTKView |
| overflow-regression.log, metrics.json | 14 App cases rerun PASS; warm worker cost mask/Curves/WB/sharp và cache trên fixture nhỏ |
| release-policy.log | 18/18 release-tooling checks PASS |
| [native-qa.json](native-qa.json), native-vi-*/native-en-* | 5 native cases: VI reopen/actual polygon+mask/Curve pointers+Undo; ENlight reopen/labels; installed launch/settings. Ngoài inventory323 |
| [local-install-receipt.json](local-install-receipt.json), main-after-install.*, installed-settings.* | Safe close/staging/backup/rollback path; Release==installed version/binary/Core/tree/mode/symlink/signature; native launch verified |
| [checksums.json](checksums.json) | File SHA256 tập cuối; không hash chính file checksums |

Full Debug `.xcresult`: `$BUILD_ROOT/test-results/PhotoAxis-20261011-125852-58878.xcresult`. Benchmark: `$BUILD_ROOT/test-results/Benchmark-20261011-130027-59374.xcresult`. Targeted: `$BUILD_ROOT/test-results/EssentialOverflow-20261011.xcresult`.

FAIL: synthetic Telex. SKIP: real portrait Vision fixture chưa có giấy phép/opt-in. Metal/QoS warnings giữ nguyên. VI pointer trước bị chặn đã chạy được, nhưng chưa full physical-input/resize/EN matrix, hardwareIME/VoiceOver/máy đích/In thật/tải dài hạn/toàn A01–A43/ký/cài sạch. [Báo cáo và chi tiết scope](../../../CONG_CU_THIET_YEU_2026-10-10.md).

Benchmark ENABLE_TESTABILITY=YES; production rebuilt sau benchmark cấu hình thường. Source giống, không đồng nhất benchmarkbinaryUUID với production. Không claim mọi máy60FPS/leak-free hoặc tất cả ứng dụng không bug. App public stable chưa được tạo/promote, không push/deploy/DMG20 ở chặng này.
