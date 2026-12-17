#!/usr/bin/env bash
# Build an UNSIGNED iPhoneOS .app/.ipa from main.m (no Xcode project needed).
set -euxo pipefail
ROOT="$(cd "$(dirname "$0")" && pwd)"
cd "$ROOT"

SDK="$(xcrun --sdk iphoneos --show-sdk-path)"
CLANG="$(xcrun --find clang)"
echo "SDK=$SDK"
"$CLANG" --version

rm -rf Payload build israce-unsigned.ipa
mkdir -p Payload/israce.app

# arm64e is what A17 Pro runs; fall back to arm64 if this clang rejects it.
if ! "$CLANG" -arch arm64e -miphoneos-version-min=26.0 -isysroot "$SDK" \
    -fobjc-arc -fblocks -O2 \
    -framework UIKit -framework Foundation -framework IOKit -framework CoreFoundation -framework CoreGraphics -framework QuartzCore \
    main.m -o Payload/israce.app/israce; then
  echo "arm64e build failed; retrying with arm64"
  "$CLANG" -arch arm64 -miphoneos-version-min=26.0 -isysroot "$SDK" \
    -fobjc-arc -fblocks -O2 \
    -framework UIKit -framework Foundation -framework IOKit -framework CoreFoundation -framework CoreGraphics -framework QuartzCore \
    main.m -o Payload/israce.app/israce
fi

cp Info.plist Payload/israce.app/Info.plist
chmod +x Payload/israce.app/israce
# Ad-hoc signature only; the user re-signs with their own Apple ID before sideloading.
codesign --force --sign - --timestamp=none Payload/israce.app || true

( cd Payload && zip -qry ../israce-unsigned.ipa israce.app )
ls -l israce-unsigned.ipa
unzip -l israce-unsigned.ipa
