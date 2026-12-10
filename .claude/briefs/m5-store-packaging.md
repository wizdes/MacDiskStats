TASK: m5-store-packaging
CHECK: scripts/build.sh store && scripts/check-store-build.sh build/store/FullDiskStats.app && zsh -n scripts/test-all.sh
FILES: scripts/build.sh (store mode only), scripts/make-store-pkg.sh, scripts/check-store-build.sh, scripts/test-all.sh, Resources/PrivacyInfo.xcprivacy, Resources/store-requirements.plist (new), docs/contract.md (store sections only)
COVERS: App Store build | -

Goal: fix audit findings R1, R2, R5, R8b, R9 in docs/audit/findings.md so the store package passes Apple's upload validation and the suite tests the store build.

1. R1: make-store-pkg.sh passes `--product Resources/store-requirements.plist` to productbuild. The plist: `arch` = [arm64], `os` = [15.0] (productbuild "product definition" format: keys `arch` array and `os` array).
2. R2: in build.sh store mode, run `xattr -cr "$app"` right before codesign. When MDS_STORE_SIGN_ID is set, MDS_STORE_PROFILE is required (fail with a clear message naming the missing "Mac App Store provisioning profile" if unset or the file is missing).
3. R5: add purpose strings to the store Info.plist: NSDesktopFolderUsageDescription, NSDocumentsFolderUsageDescription, NSDownloadsFolderUsageDescription, NSRemovableVolumesUsageDescription, NSNetworkVolumesUsageDescription. Text pattern: "FullDiskStats reads file names and sizes in your <place> to show what uses space. It never changes or uploads them." Add them to the contract's Info.plist list and to the checker.
4. R8b: check the STORE binary with `nm -u` for systemUptime / mach_absolute_time (the release/store binary, not debug). Keep SystemBootTime 35F9.1 only if found (say which in the commit message). Remove FileTimestamp DDA9.1 unless the UI shows dates (grep Main.swift for modTime/date display); keep 3B52.1.
5. R9: check-store-build.sh additionally asserts: `lipo -archs` is exactly arm64; `xattr -lr <app>` is empty; the entitlements hold exactly the 3 contract keys when ad-hoc signed (no others). test-all.sh: after the release checks, add `scripts/build.sh store > build/test-store-build.log 2>&1` recorded as 'store swiftc build' and `scripts/check-store-build.sh build/store/FullDiskStats.app > build/test-store-check.log 2>&1` recorded as 'store bundle checks' (copy the record style already used). The checker's launch smoke test must stop only its own PID.
Neighbours: Main.swift and FolderAccess.swift are owned by other tasks. Do not change any existing test assertion.
Commit before you stop.
