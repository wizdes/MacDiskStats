#!/bin/zsh
set -euo pipefail
mode=${1:-debug}
if [[ "$mode" != debug && "$mode" != release && "$mode" != measure && "$mode" != store ]]; then echo 'usage: build.sh [debug|release|measure|store] [--out DIR]' >&2; exit 2; fi
shift || true
out=build
if [[ "$mode" == store ]]; then out=build/store; fi
if [[ ${1:-} == --out ]]; then out=${2:?missing output directory}; fi
mkdir -p "$out/tmp" "$out/module-cache"
export TMPDIR="$(cd "$out/tmp" && pwd)/"
export CLANG_MODULE_CACHE_PATH="$(cd "$out/module-cache" && pwd)"
start=$SECONDS
if [[ "$mode" == store ]]; then
  # Mac App Store build: DiskCore and the app only, release flags plus -D STORE.
  # A real signing identity without its provisioning profile fails the upload (ITMS-90287), so stop first.
  if [[ -n "${MDS_STORE_SIGN_ID:-}" ]]; then
    if [[ -z "${MDS_STORE_PROFILE:-}" || ! -f "${MDS_STORE_PROFILE:-}" ]]; then
      echo 'Mac App Store provisioning profile is required when MDS_STORE_SIGN_ID is set: set MDS_STORE_PROFILE to the .provisionprofile file' >&2
      exit 2
    fi
  fi
  store_opt=(-O -wmo -D STORE)
  swiftc -swift-version 6 -target arm64-apple-macos15.0 -module-cache-path "$CLANG_MODULE_CACHE_PATH" "${store_opt[@]}" -parse-as-library -emit-module -emit-object -module-name DiskCore Sources/DiskCore/*.swift -emit-module-path "$out/DiskCore.swiftmodule" -o "$out/DiskCore.o"
  libtool -static -o "$out/libDiskCore.a" "$out/DiskCore.o"
  # SDK and Xcode values come from the active toolchain. Command Line Tools alone have no xcodebuild,
  # so fall back to the newest installed Xcode unless DEVELOPER_DIR is already set.
  if ! xcodebuild -version >/dev/null 2>&1; then
    if [[ -z "${DEVELOPER_DIR:-}" ]]; then
      xcode_app="$(ls -d /Applications/Xcode*.app 2>/dev/null | sort | tail -1 || true)"
      [[ -n "$xcode_app" ]] || { echo 'store build needs full Xcode (xcodebuild -version failed and no /Applications/Xcode*.app); install Xcode or set DEVELOPER_DIR' >&2; exit 2; }
      export DEVELOPER_DIR="$xcode_app/Contents/Developer"
    fi
  fi
  xcode_text="$(xcodebuild -version)" || { echo 'xcodebuild -version failed; set DEVELOPER_DIR to a full Xcode' >&2; exit 2; }
  xcode_num="$(printf '%s\n' "$xcode_text" | awk '/^Xcode/ {print $2}')"
  xcode_build="$(printf '%s\n' "$xcode_text" | awk '/^Build version/ {print $3}')"
  xcode_major="${xcode_num%%.*}"
  xcode_minor="${xcode_num#*.}"
  dt_xcode="$(printf '%04d' $(( xcode_major * 100 + xcode_minor * 10 )))"
  sdk_version="$(xcrun --show-sdk-version)"
  sdk_build="$(xcrun --show-sdk-build-version)"
  machine_build="$(sw_vers -buildVersion)"
  store_app="$out/FullDiskStats.app"
  mkdir -p "$store_app/Contents/MacOS" "$store_app/Contents/Resources"
  cat > "$store_app/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>dev.yili.FullDiskStats</string>
<key>CFBundleName</key><string>FullDiskStats</string>
<key>CFBundleDisplayName</key><string>FullDiskStats</string>
<key>CFBundleExecutable</key><string>FullDiskStats</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleIconFile</key><string>AppIcon</string>
<key>CFBundleInfoDictionaryVersion</key><string>6.0</string>
<key>CFBundleDevelopmentRegion</key><string>en</string>
<key>CFBundleSupportedPlatforms</key><array><string>MacOSX</string></array>
<key>DTPlatformName</key><string>macosx</string>
<key>DTPlatformVersion</key><string>${sdk_version}</string>
<key>DTSDKName</key><string>macosx${sdk_version}</string>
<key>DTSDKBuild</key><string>${sdk_build}</string>
<key>DTXcode</key><string>${dt_xcode}</string>
<key>DTXcodeBuild</key><string>${xcode_build}</string>
<key>DTPlatformBuild</key><string>${sdk_build}</string>
<key>DTCompiler</key><string>com.apple.compilers.llvm.clang.1_0</string>
<key>BuildMachineOSBuild</key><string>${machine_build}</string>
<key>CFBundleShortVersionString</key><string>1.2.0</string>
<key>CFBundleVersion</key><string>${MDS_BUILD_NUMBER:-1}</string>
<key>LSMinimumSystemVersion</key><string>15.0</string>
<key>LSApplicationCategoryType</key><string>public.app-category.utilities</string>
<key>ITSAppUsesNonExemptEncryption</key><false/>
<key>NSHumanReadableCopyright</key><string>Copyright © 2026 Yi Li</string>
<key>NSDesktopFolderUsageDescription</key><string>FullDiskStats reads file names and sizes in your Desktop folder to show what uses space. It never changes or uploads them.</string>
<key>NSDocumentsFolderUsageDescription</key><string>FullDiskStats reads file names and sizes in your Documents folder to show what uses space. It never changes or uploads them.</string>
<key>NSDownloadsFolderUsageDescription</key><string>FullDiskStats reads file names and sizes in your Downloads folder to show what uses space. It never changes or uploads them.</string>
<key>NSRemovableVolumesUsageDescription</key><string>FullDiskStats reads file names and sizes in your removable volumes to show what uses space. It never changes or uploads them.</string>
<key>NSNetworkVolumesUsageDescription</key><string>FullDiskStats reads file names and sizes in your network volumes to show what uses space. It never changes or uploads them.</string>
<key>NSHighResolutionCapable</key><true/>
</dict></plist>
PLIST
  swiftc -swift-version 6 -target arm64-apple-macos15.0 -module-cache-path "$CLANG_MODULE_CACHE_PATH" "${store_opt[@]}" -I "$out" Sources/MacDiskStatsApp/*.swift "$out/libDiskCore.a" -framework AppKit -framework QuickLookUI -o "$store_app/Contents/MacOS/FullDiskStats"
  cp Resources/AppIcon.icns "$store_app/Contents/Resources/AppIcon.icns"
  cp Resources/PrivacyInfo.xcprivacy "$store_app/Contents/Resources/PrivacyInfo.xcprivacy"
  if [[ -n "${MDS_STORE_PROFILE:-}" ]]; then cp "$MDS_STORE_PROFILE" "$store_app/Contents/embedded.provisionprofile"; fi
  # Quarantine and other copied attributes must not reach the upload (ITMS-91109).
  xattr -cr "$store_app"
  if [[ -n "${MDS_STORE_SIGN_ID:-}" ]]; then
    # A real identity needs the team and application identifiers in a generated copy of the entitlements.
    team="${MDS_TEAM_ID:?MDS_TEAM_ID is required when MDS_STORE_SIGN_ID is set}"
    store_ent="$out/tmp/FullDiskStats-Store.entitlements"
    cp Resources/FullDiskStats-Store.entitlements "$store_ent"
    /usr/libexec/PlistBuddy -c "Add :com.apple.application-identifier string $team.dev.yili.FullDiskStats" "$store_ent"
    /usr/libexec/PlistBuddy -c "Add :com.apple.developer.team-identifier string $team" "$store_ent"
    codesign --force --timestamp --options runtime --sign "$MDS_STORE_SIGN_ID" --entitlements "$store_ent" "$store_app"
  else
    codesign --force --sign - --entitlements Resources/FullDiskStats-Store.entitlements "$store_app"
  fi
  echo "build store: $((SECONDS-start)) seconds"
  exit 0
fi
opt=()
if [[ "$mode" == release ]]; then opt=(-O -wmo); elif [[ "$mode" == measure ]]; then opt=(-O -g -D DEBUG); else opt=(-Onone -g -wmo -D DEBUG); fi
coreOpt=("${opt[@]}")
if [[ "$mode" == measure ]]; then coreOpt+=(-wmo); fi
swiftc -swift-version 6 -target arm64-apple-macos15.0 -module-cache-path "$CLANG_MODULE_CACHE_PATH" "${coreOpt[@]}" -parse-as-library -emit-module -emit-object -module-name DiskCore Sources/DiskCore/*.swift -emit-module-path "$out/DiskCore.swiftmodule" -o "$out/DiskCore.o"
libtool -static -o "$out/libDiskCore.a" "$out/DiskCore.o"
swiftc -swift-version 6 -target arm64-apple-macos15.0 -module-cache-path "$CLANG_MODULE_CACHE_PATH" "${opt[@]}" -I "$out" Sources/macdiskstats-bench/*.swift "$out/libDiskCore.a" -o "$out/macdiskstats-bench"
swiftc -swift-version 6 -target arm64-apple-macos15.0 -module-cache-path "$CLANG_MODULE_CACHE_PATH" "${opt[@]}" -I "$out" Tools/macdiskstats-map/*.swift "$out/libDiskCore.a" -o "$out/macdiskstats-map"
swiftc -swift-version 6 -target arm64-apple-macos15.0 -module-cache-path "$CLANG_MODULE_CACHE_PATH" "${opt[@]}" -I "$out" Tools/scan-lab/*.swift "$out/libDiskCore.a" -o "$out/scan-lab"
swiftc -swift-version 6 -target arm64-apple-macos15.0 -module-cache-path "$CLANG_MODULE_CACHE_PATH" "${opt[@]}" -I "$out" Tests/checks/*.swift "$out/libDiskCore.a" -o "$out/checks"
app="$out/MacDiskStats.app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cat > "$app/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>dev.yili.MacDiskStats</string>
<key>CFBundleName</key><string>MacDiskStats</string>
<key>CFBundleDisplayName</key><string>MacDiskStats</string>
<key>CFBundleExecutable</key><string>MacDiskStats</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleIconFile</key><string>AppIcon</string>
<key>CFBundleShortVersionString</key><string>1.1.2</string>
<key>CFBundleVersion</key><string>1</string>
<key>LSMinimumSystemVersion</key><string>15.0</string>
<key>LSApplicationCategoryType</key><string>public.app-category.utilities</string>
<key>NSHumanReadableCopyright</key><string>Copyright © 2026 Yi Li</string>
<key>NSHighResolutionCapable</key><true/>
</dict></plist>
PLIST
if [[ "$mode" == debug && -n "${MDS_DISPLAY_NAME:-}" ]]; then plutil -replace CFBundleDisplayName -string "$MDS_DISPLAY_NAME" "$app/Contents/Info.plist"; fi
swiftc -swift-version 6 -target arm64-apple-macos15.0 -module-cache-path "$CLANG_MODULE_CACHE_PATH" "${opt[@]}" -I "$out" Sources/MacDiskStatsApp/*.swift "$out/libDiskCore.a" -framework AppKit -framework QuickLookUI -o "$app/Contents/MacOS/MacDiskStats"
swiftc -swift-version 6 -target arm64-apple-macos15.0 -module-cache-path "$CLANG_MODULE_CACHE_PATH" "${opt[@]}" -I "$out" Tools/make-icon/*.swift "$out/libDiskCore.a" -framework AppKit -o "$out/make-icon"
"$out/make-icon" "$out/AppIcon.iconset"
if ! iconutil -c icns "$out/AppIcon.iconset" -o Resources/AppIcon.icns; then
  echo 'iconutil could not pack AppIcon.icns here; run scripts/pack-icon.sh outside this sandbox' >&2
fi
if [[ -s Resources/AppIcon.icns ]]; then cp Resources/AppIcon.icns "$app/Contents/Resources/AppIcon.icns"; fi
if [[ "$mode" == release ]]; then
  sign_id="${MDS_SIGN_ID:-${CUSHION_SIGN_ID:-}}"
  if [[ -n "$sign_id" ]]; then
    codesign --force --options runtime --timestamp --sign "$sign_id" --entitlements Resources/MacDiskStats.entitlements "$app"
  else
    codesign --force --sign - --entitlements Resources/MacDiskStats.entitlements "$app"
  fi
else
  codesign --force --sign - "$app"
fi
echo "build $mode: $((SECONDS-start)) seconds"
