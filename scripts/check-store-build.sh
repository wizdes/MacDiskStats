#!/bin/zsh
# Checks a store build: Info.plist values, code signature, sandbox entitlements,
# privacy manifest, icon, architectures, no debug-only strings, and a launch smoke test.
#   scripts/check-store-build.sh APP
# Prints PASS and FAIL lines, then a count. Exits 1 on any FAIL.
set -euo pipefail

app="${1:-}"
pass_count=0
fail_count=0
pass() { printf 'PASS: %s\n' "$1"; pass_count=$((pass_count+1)); }
fail() { printf 'FAIL: %s\n' "$1"; fail_count=$((fail_count+1)); }

if [[ -z "$app" || ! -d "$app" ]]; then
  echo "usage: scripts/check-store-build.sh APP" >&2
  exit 1
fi
# ps reports absolute paths, so the launch check needs one too.
app="$(cd "$app" && pwd)"
plist="$app/Contents/Info.plist"
buddy=/usr/libexec/PlistBuddy
scratch="$(mktemp -d)"
trap 'trash "$scratch"' EXIT

# Info.plist values from the contract.
expect_value() {
  local key="$1" want="$2" got
  got="$("$buddy" -c "Print :$key" "$plist" 2>/dev/null || true)"
  if [[ "$got" == "$want" ]]; then pass "Info.plist $key = $want"; else fail "Info.plist $key is '${got:-missing}', want '$want'"; fi
}
expect_value CFBundleIdentifier dev.yili.FullDiskStats
expect_value CFBundleName FullDiskStats
expect_value CFBundleDisplayName FullDiskStats
expect_value CFBundleExecutable FullDiskStats
expect_value CFBundlePackageType APPL
expect_value CFBundleIconFile AppIcon
expect_value CFBundleInfoDictionaryVersion 6.0
expect_value CFBundleDevelopmentRegion en
expect_value CFBundleSupportedPlatforms:0 MacOSX
expect_value DTPlatformName macosx
expect_value CFBundleShortVersionString 1.2.0
expect_value CFBundleVersion "${MDS_BUILD_NUMBER:-1}"
expect_value LSMinimumSystemVersion 15.0
expect_value LSApplicationCategoryType public.app-category.utilities
expect_value ITSAppUsesNonExemptEncryption false
expect_value NSHumanReadableCopyright "Copyright © 2026 Yi Li"
expect_value NSHighResolutionCapable true
for key in DTSDKName DTPlatformVersion DTSDKBuild DTXcode DTXcodeBuild; do
  got="$("$buddy" -c "Print :$key" "$plist" 2>/dev/null || true)"
  if [[ -n "$got" ]]; then pass "Info.plist $key is set ($got)"; else fail "Info.plist $key is missing or empty"; fi
done

binary="$app/Contents/MacOS/FullDiskStats"
if [[ ! -x "$binary" ]]; then
  fail "binary missing: $binary"
  printf '%s passed, %s failed\n' "$pass_count" "$fail_count"
  exit 1
fi

# Code signature must verify strictly.
if codesign --verify --strict --deep "$app" 2>"$scratch/verify.txt"; then
  pass 'codesign --verify --strict --deep passes'
else
  fail "codesign --verify --strict --deep failed: $(cat "$scratch/verify.txt")"
fi

# Sandbox entitlements: the three store keys, no temporary exception.
ent_file="$scratch/entitlements.plist"
codesign -d --entitlements :- "$app" > "$ent_file" 2>/dev/null || true
if python3 -I - "$ent_file" <<'PY'
import plistlib, sys
with open(sys.argv[1], 'rb') as f:
    data = f.read()
ent = plistlib.loads(data) if data.strip() else {}
want = ['com.apple.security.app-sandbox',
        'com.apple.security.files.user-selected.read-only',
        'com.apple.security.files.bookmarks.app-scope']
missing = [k for k in want if ent.get(k) is not True]
sys.exit(1 if missing else 0)
PY
then
  pass 'entitlements have app-sandbox, user-selected.read-only and bookmarks.app-scope'
else
  fail 'entitlements are missing a store key'
fi
if grep -q 'temporary-exception' "$ent_file"; then
  fail 'entitlements contain temporary-exception'
else
  pass 'entitlements have no temporary-exception'
fi

# Privacy manifest.
manifest="$app/Contents/Resources/PrivacyInfo.xcprivacy"
if [[ -f "$manifest" ]]; then
  pass 'PrivacyInfo.xcprivacy present'
  if plutil -lint "$manifest" >/dev/null; then pass 'PrivacyInfo.xcprivacy passes plutil -lint'; else fail 'PrivacyInfo.xcprivacy fails plutil -lint'; fi
else
  fail 'PrivacyInfo.xcprivacy missing from Contents/Resources'
fi

# Icon must contain a 1024 px image (512 pt @2x).
icns="$app/Contents/Resources/AppIcon.icns"
if [[ -f "$icns" ]] && iconutil -c iconset "$icns" -o "$scratch/AppIcon.iconset" 2>"$scratch/iconutil.txt" && [[ -f "$scratch/AppIcon.iconset/icon_512x512@2x.png" ]]; then
  width="$(sips -g pixelWidth "$scratch/AppIcon.iconset/icon_512x512@2x.png" | awk '/pixelWidth/ {print $2}')"
  if [[ "$width" == 1024 ]]; then pass 'AppIcon.icns has a 1024 px image'; else fail "AppIcon.icns 512@2x image is ${width:-unknown} px, want 1024"; fi
else
  fail "AppIcon.icns missing or unreadable: $(cat "$scratch/iconutil.txt" 2>/dev/null || true)"
fi

# Architectures, printed for the record.
archs="$(lipo -archs "$binary" 2>&1 || true)"
printf 'INFO: binary architectures: %s\n' "$archs"
if [[ -n "$archs" ]]; then pass 'lipo -archs read the binary'; else fail 'lipo -archs printed nothing'; fi

# Debug-only strings must not ship.
if grep -aqF -e '--e2e' -e 'DebugSnapshot' "$binary"; then
  fail 'binary contains --e2e or DebugSnapshot'
else
  pass 'binary has no --e2e or DebugSnapshot strings'
fi

# Launch smoke test: start it in the background, wait up to 5 s for its process, then quit that PID.
open -n -g "$app" --args
pid=""
for _ in 1 2 3 4 5 6 7 8 9 10; do
  sleep 0.5
  while read -r p args; do
    if [[ "$args" == "$binary"* ]]; then pid="$p"; break; fi
  done < <(ps -axo pid=,args=)
  [[ -n "$pid" ]] && break
done
if [[ -n "$pid" ]]; then
  pass "app process is alive (pid $pid)"
else
  fail 'app process did not start within 5 s'
fi
sleep 1
if [[ -d "$HOME/Library/Containers/dev.yili.FullDiskStats" ]]; then
  pass 'sandbox container ~/Library/Containers/dev.yili.FullDiskStats exists'
else
  fail 'sandbox container ~/Library/Containers/dev.yili.FullDiskStats is missing'
fi
if [[ -n "$pid" ]]; then
  kill "$pid" 2>/dev/null || true
  pass "sent quit to pid $pid"
fi

printf '%s passed, %s failed\n' "$pass_count" "$fail_count"
if (( fail_count > 0 )); then exit 1; fi
