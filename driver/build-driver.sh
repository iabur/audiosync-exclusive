#!/bin/bash
# Builds the SoloSync virtual audio device (a renamed BlackHole, GPL-3) into
# .build/driver/SoloSync.driver. build.sh puts it inside SoloSync.app, which
# offers to install it.
#
# Output only, 48 kHz, two channels. It reports 9600 frames (200 ms) as both
# its safety offset and its stream latency, about 400 ms in all: apps that
# play video wait that long for the sound, which covers AirPlay's delay.
set -euo pipefail
cd "$(dirname "$0")"
out="../.build/driver"
derived="$out/derived"
xcodebuild -quiet -project BlackHole.xcodeproj -scheme BlackHole -configuration Release \
  -derivedDataPath "$derived" \
  PRODUCT_BUNDLE_IDENTIFIER=io.github.iabur.SoloSyncDevice PRODUCT_NAME=SoloSync \
  CODE_SIGN_IDENTITY=- CODE_SIGN_STYLE=Manual DEVELOPMENT_TEAM= \
  GCC_PREPROCESSOR_DEFINITIONS='$GCC_PREPROCESSOR_DEFINITIONS kDriver_Name=\"SoloSync\" kPlugIn_BundleID=\"io.github.iabur.SoloSyncDevice\" kHas_Driver_Name_Format=false kDevice_Name=\"SoloSync\" kManufacturer_Name=\"SoloSync\" kDevice_HasInput=false kDevice2_HasInput=false kDevice2_HasOutput=false kSampleRates=48000 kLatency_Frame_Size=9600' \
  build
rm -rf "$out/SoloSync.driver"
ditto "$derived/Build/Products/Release/SoloSync.driver" "$out/SoloSync.driver"
# SoloSync installs the device again when this number is higher than the installed one's.
/usr/libexec/PlistBuddy -c "Add :SoloSyncDeviceRevision integer 5" "$out/SoloSync.driver/Contents/Info.plist"
codesign --force --sign - "$out/SoloSync.driver"
echo "Built $out/SoloSync.driver"
