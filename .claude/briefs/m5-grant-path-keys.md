TASK: m5-grant-path-keys
CHECK: scripts/build.sh debug && build/checks | tail -3 && swiftc -swift-version 6 -target arm64-apple-macos15.0 -D STORE -typecheck -I build Sources/MacDiskStatsApp/*.swift
FILES: Sources/MacDiskStatsApp/FolderAccess.swift, Sources/DiskCore/AccessPaths.swift, Tests/checks/Extended.swift (access-path checks only)
COVERS: Folder access | -

Goal: fix audit finding R7 in docs/audit/findings.md: a grant saved for a folder under /private (e.g. /private/tmp/x) is keyed by the standardized path, but NSURL reports /tmp/x, so begin() never finds it and the Open panel returns forever.

Fix: one canonical form for both saving and looking up. Add `public static func canonical(_ path: String) -> String` to AccessPaths: resolves symlinks with `URL(fileURLWithPath:).resolvingSymlinksInPath().path` — but that maps /private/tmp → /tmp; instead use realpath(3) (`realpath(path, nil)`, free the result) which gives /private/tmp, falling back to the standardized input if realpath fails (file gone). Then FolderAccess.save keys by canonical(url.path), and begin/canRead look up canonical(path). Grants already stored under other forms still work because lookup tries canonical(path) and the raw path. AccessPaths.covers/bestGrant stay pure (no file access) — canonical is the only function that touches the file system.
Tests (Extended.swift, existing check style): canonical("/tmp") == "/private/tmp"; canonical of a missing path returns its standardized input; covers(granted: canonical("/tmp"), path: canonical("/tmp/…an existing temp dir")) is true.
Neighbours: Main.swift owned by other tasks; do not touch it.
Commit before you stop.
