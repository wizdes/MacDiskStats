TASK: m2-store-build-script
CHECK: scripts/build.sh store && scripts/check-store-build.sh build/store/FullDiskStats.app
FILES: scripts/build.sh, scripts/check-store-build.sh (new), scripts/make-store-pkg.sh (new), Resources/FullDiskStats-Store.entitlements (new), Resources/PrivacyInfo.xcprivacy (new)
COVERS: App Store build | -

Goal: add a `store` mode to scripts/build.sh that makes build/store/FullDiskStats.app for the Mac App Store, plus a checker and a package script. Read docs/contract.md first; match its "Build modes", "Store entitlements" and "Privacy manifest" sections word for word.

Details:
- build.sh: accept `store` as a mode (usage text too). Default out dir for store is `build/store` (still honors `--out`). Use release flags `-O -wmo` plus `-D STORE`. In store mode build DiskCore and the app only (skip bench, map, scan-lab, checks, make-icon; copy the existing Resources/AppIcon.icns). App bundle name, executable name and Info.plist values come from the contract. Copy Resources/PrivacyInfo.xcprivacy into Contents/Resources. If $MDS_STORE_PROFILE is set, copy it to Contents/embedded.provisionprofile. Sign: `codesign --force --timestamp --options runtime --sign "$MDS_STORE_SIGN_ID" --entitlements Resources/FullDiskStats-Store.entitlements` when the variable is set, else ad-hoc `--sign -` with the same entitlements (no --timestamp for ad-hoc). The debug, release and measure modes must produce exactly what they do today.
- Resources/FullDiskStats-Store.entitlements: copy the style of Resources/MacDiskStats.entitlements; keys from the contract only.
- Resources/PrivacyInfo.xcprivacy: a plist with the contract's keys. Validate with `plutil -lint`.
- scripts/check-store-build.sh <app>: fails (exit 1, prints FAIL lines) unless: Info.plist has every contract value (use `/usr/libexec/PlistBuddy`); `codesign -d --entitlements :- <app>` shows app-sandbox, user-selected.read-only and bookmarks.app-scope and does NOT contain `temporary-exception`; PrivacyInfo.xcprivacy exists and passes `plutil -lint`; `lipo -archs` of the binary is printed; the binary strings do not contain `--e2e` or `DebugSnapshot`. Prints PASS lines and a final count. Copy the PASS/FAIL style of scripts/check-entitlements.sh.
- scripts/make-store-pkg.sh <app> <out.pkg>: runs `productbuild --component <app> /Applications --sign "$MDS_STORE_INSTALLER_ID" <out.pkg>`. If MDS_STORE_INSTALLER_ID is unset, or `security find-identity -v` does not list it, print a clear message naming the missing "Mac Installer Distribution" certificate and exit 2. Also print the upload command the user will run later: `xcrun altool --upload-package <out.pkg> --type macos --apiKey <KEY_ID> --apiIssuer <ISSUER_ID>` (placeholders, never real values). Do not run the upload.
- Do not touch Sources/ (other tasks own it). The store build must compile against today's Sources even before those tasks land: `-D STORE` only adds code paths.
- Shell: zsh, `set -euo pipefail`, no rm -rf; use `trash` if you must delete.
Commit before you stop.
