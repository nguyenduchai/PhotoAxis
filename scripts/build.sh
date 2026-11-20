#!/bin/bash
set -euo pipefail
source "$(dirname "$0")/environment.sh"
configuration="${1:-Debug}"
if [[ "$configuration" != Debug && "$configuration" != Release ]]; then
  echo "Usage: scripts/build.sh [Debug|Release]" >&2
  exit 2
fi
xcodebuild -checkFirstLaunchStatus
xcodebuild -project ViePhoto.xcodeproj -scheme ViePhoto -configuration "$configuration" \
  -destination 'platform=macOS,arch=arm64' -derivedDataPath "$VIEPHOTO_BUILD_ROOT/DerivedData" \
  CODE_SIGN_IDENTITY=- DEVELOPMENT_TEAM= build
echo "App: $VIEPHOTO_BUILD_ROOT/DerivedData/Build/Products/$configuration/ViePhoto.app"
