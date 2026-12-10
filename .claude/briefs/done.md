# Done: MacDiskStats → FullDiskStats App Store prep (branch build/app-store vs main)

## Spec (user's words)
Prep MacDiskStats for the Mac App Store. Fix the "running" phase so it doesn't look weird (calmer, fewer movements). Thorough bug audit with several adversarial reviews (UI, UX, corner cases, ...). Fix all issues and iterate. Prep the notes to submit to the App Store.

## User decisions
Store access by pick-a-folder (NSOpenPanel + security-scoped read-only bookmarks), DMG keeps the / read-only exception; store name FullDiskStats; free, DMG stays; scanning view concept A (fill the known disk, fixed columns, striped remainder, Step 1/2 bars, Stop).

## What was built
- Store build: scripts/build.sh store (-D STORE), entitlements (sandbox, user-selected read-only, bookmarks app-scope), PrivacyInfo.xcprivacy, purpose strings, Xcode-like Info.plist keys, check-store-build.sh (44 checks incl. sandboxed launch), make-store-pkg.sh (arm64 requirements plist), store checks in test-all.sh.
- Folder access: FolderAccess (bookmarks, canonical paths), AccessPaths (pure), start-sheet rows for granted folders, re-ask once on permission failure.
- Calm scanning view: focus-top-folder scan order (O(1) queues), LiveScan.finishedTopFolders/folderTree/snapshot(mapTypesOf:), ScanColumns (fixed columns, folder-scan doubling scale), MapView.showColumns + stripe + crossfade, Step 1/2 status, Stop button, pinned type colours, steady lists.
- Audit: 5 lenses + re-audit, 66 findings in docs/audit/findings.md with status per row.
- Fixes: windows/menus (use-after-free, start sheet scroll, menus, Quick Look, Top 100), scan flow (Frees "–" until step 2, readable errors, re-ask, empty state, free space), scanner corner cases (step 2 survives changed folders, iterative treemap, deep paths, deterministic hard-link owner, symlink/trailing-slash roots, non-APFS Frees and sizes, cancel), speed (main-thread work per tick 193-629 ms → 18 ms debug on 20k folders), the NFC/NFD duplicate-key crash.
- Store notes: docs/appstore/{listing,privacy,review-notes,submit-steps}.md; scripts/store-shots.py.
- Router (live config, ~/work main): per-project check time limit (.claude/router.json).

## Known open items
- Unit check "vanished live folder stays sizing or looks successful" races its 1 ms poll and now fails most runs (scanner faster); root cause shown; rewriting the test needs the user's OK.
- Follow-ups: C12 lock hold for huge zoomed folders, P12 wide-folder apply budget test, types reload gating, "Files here" column, U2 row-0 hook, A5 untested behaviours, A3 untested (STORE only).
