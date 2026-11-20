#!/bin/bash
set -euo pipefail
source "$(dirname "$0")/environment.sh"
python3 scripts/generate-project.py --check
python3 scripts/check-localization.py
plutil -lint Config/Info.plist ViePhoto.xcodeproj/project.pbxproj
xcodebuild -checkFirstLaunchStatus
mkdir -p "$VIEPHOTO_BUILD_ROOT/test-results"
result="$VIEPHOTO_BUILD_ROOT/test-results/ViePhoto-$(date +%Y%m%d-%H%M%S)-$$.xcresult"
test_status=0
xcodebuild -project ViePhoto.xcodeproj -scheme ViePhoto -configuration Debug \
  -destination 'platform=macOS,arch=arm64' -derivedDataPath "$VIEPHOTO_BUILD_ROOT/DerivedData" \
  -resultBundlePath "$result" CODE_SIGN_IDENTITY=- DEVELOPMENT_TEAM= test || test_status=$?
# Preserve XCTest's failure status while keeping its diagnostic bundle findable.
echo "Test result: $result"
exit "$test_status"
