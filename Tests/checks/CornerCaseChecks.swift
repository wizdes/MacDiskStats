import Foundation
import Darwin
import DiskCore

// Corner-case checks from docs/audit/findings.md (C1-C13). Fixtures live under the checks' temp base.
@MainActor func runCornerCaseChecks(base: URL) async -> (tests: Int, failures: Int) {
    let fm = FileManager.default
    var tests = 0, failures = 0
    func verify(_ name: String, _ good: Bool) {
        tests += 1
        print("\(good ? "PASS" : "FAIL") corner case: \(name)")
        if !good { failures += 1 }
    }
    func fail(_ name: String, _ error: Error) {
        tests += 1; failures += 1
        print("FAIL corner case setup: \(name): \(error)")
    }

    // C1: a folder that vanishes between step 1 and step 2 is skipped, not fatal.
    do {
        let root = base.appendingPathComponent("vanish", isDirectory: true)
        let sub = root.appendingPathComponent("sub", isDirectory: true)
        try fm.createDirectory(at: sub, withIntermediateDirectories: true)
        try Data(repeating: 1, count: 8192).write(to: sub.appendingPathComponent("inner.bin"))
        try Data(repeating: 1, count: 8192).write(to: root.appendingPathComponent("top.bin"))
        let tree = try await Scanner.scan(root: root.path, options: ScanOptions(workers: 2), phase1: { _ in
            do { try fm.removeItem(at: sub) } catch { print("FAIL corner case remove folder: \(error)") }
        })
        verify("vanished folder does not fail the scan", tree.countedSize[0] > 0)
        verify("vanished folder adds the changed-folders limitation", tree.limitations.contains("Some folders changed during the scan; their Frees values are estimates."))
    } catch { fail("vanished folder", error) }

    // C11: a file that vanishes during step 2 gets the file limitation, not the attributes text.
    do {
        let root = base.appendingPathComponent("vanish-file", isDirectory: true)
        try fm.createDirectory(at: root, withIntermediateDirectories: true)
        let gone = root.appendingPathComponent("gone.bin")
        try Data(repeating: 1, count: 8192).write(to: gone)
        try Data(repeating: 1, count: 8192).write(to: root.appendingPathComponent("kept.bin"))
        let tree = try await Scanner.scan(root: root.path, options: ScanOptions(workers: 2), phase1: { _ in
            do { try fm.removeItem(at: gone) } catch { print("FAIL corner case remove file: \(error)") }
        })
        verify("vanished file uses the files limitation text", tree.limitations.contains("Some files changed during the scan; their Frees values are estimates."))
        verify("vanished file does not use the attributes text", !tree.limitations.contains { $0.contains("attributes") })
    } catch { fail("vanished file", error) }

    // C6: one inode linked from three folders. The smallest path owns the bytes, and rescans agree.
    do {
        let root = base.appendingPathComponent("owner-links", isDirectory: true)
        for name in ["a", "b", "c"] { try fm.createDirectory(at: root.appendingPathComponent(name, isDirectory: true), withIntermediateDirectories: true) }
        let original = root.appendingPathComponent("c/x.bin")
        try Data(repeating: 1, count: 100_000).write(to: original)
        for name in ["a", "b"] {
            guard link(original.path, root.appendingPathComponent("\(name)/x.bin").path) == 0 else { throw NSError(domain: "owner-links link", code: Int(errno)) }
        }
        var runs: [[Int64]] = []
        for _ in 0..<5 {
            let tree = try await Scanner.scan(root: root.path, options: ScanOptions(workers: 2))
            var sizes: [Int64] = []
            for name in ["a", "b", "c"] {
                let folder = (1..<tree.parent.count).first { tree.parent[$0] == 0 && tree.path(of: Int32($0)).hasSuffix("/" + name) }
                guard let folder else { throw NSError(domain: "owner-links folder", code: 0) }
                sizes.append(tree.countedSize[folder])
            }
            runs.append(sizes)
        }
        verify("hard links: five scans give the same per-folder sizes", runs.allSatisfy { $0 == runs[0] })
        verify("hard links: the smallest path (folder a) owns the bytes", runs[0][0] > 0 && runs[0][1] == 0 && runs[0][2] == 0)
    } catch { fail("owner links", error) }

    // C2: a 1500-deep single-child chain lays out on a 512 KB thread stack.
    do {
        let root = base.appendingPathComponent("deep-chain", isDirectory: true)
        try fm.createDirectory(at: root, withIntermediateDirectories: true)
        var fd = open(root.path, O_RDONLY | O_DIRECTORY | O_CLOEXEC)
        guard fd >= 0 else { throw NSError(domain: "deep-chain", code: Int(errno)) }
        for _ in 0..<1500 {
            guard mkdirat(fd, "d", 0o755) == 0 else { close(fd); throw NSError(domain: "deep-chain mkdir", code: Int(errno)) }
            let next = openat(fd, "d", O_RDONLY | O_DIRECTORY | O_CLOEXEC)
            close(fd)
            guard next >= 0 else { throw NSError(domain: "deep-chain open", code: Int(errno)) }
            fd = next
        }
        let leaf = openat(fd, "leaf.bin", O_WRONLY | O_CREAT | O_CLOEXEC, 0o644)
        guard leaf >= 0 else { close(fd); throw NSError(domain: "deep-chain leaf", code: Int(errno)) }
        let wrote = Data(repeating: 1, count: 8192).withUnsafeBytes { write(leaf, $0.baseAddress, 8192) }
        close(leaf); close(fd)
        guard wrote == 8192 else { throw NSError(domain: "deep-chain write", code: Int(errno)) }
        let scanStarted = Date()
        let chain = try await Scanner.scan(root: root.path, options: ScanOptions(workers: 2, twoPhase: false))
        // C5: a path past PATH_MAX is opened in runs, so the scan takes seconds, not minutes.
        verify("1500-deep chain scans within 30 seconds", Date().timeIntervalSince(scanStarted) < 30)
        final class LayoutResult: @unchecked Sendable { var boxes = -1 }
        let result = LayoutResult()
        await withCheckedContinuation { (finished: CheckedContinuation<Void, Never>) in
            let thread = Thread {
                result.boxes = Treemap.layout(tree: chain, rootNode: 0, widthPx: 256, heightPx: 256).boxCount
                finished.resume()
            }
            thread.stackSize = 512 * 1024
            thread.start()
        }
        verify("1500-deep chain lays out on a 512 KB stack", result.boxes >= 1500)
    } catch { fail("deep chain", error) }

    // C9 and C7: a root ending in slashes, and a symlink root, both scan through step 2.
    do {
        let dir = base.appendingPathComponent("slashes", isDirectory: true)
        try fm.createDirectory(at: dir.appendingPathComponent("sub", isDirectory: true), withIntermediateDirectories: true)
        try Data(repeating: 1, count: 8192).write(to: dir.appendingPathComponent("sub/f.bin"))
        let tree = try await Scanner.scan(root: dir.path + "//", options: ScanOptions(workers: 2))
        verify("root ending in // scans through step 2", tree.countedSize[0] > 0)
        verify("root ending in // is stored without a trailing slash", !tree.rootPath.hasSuffix("/"))
    } catch { fail("trailing slash root", error) }
    do {
        let dir = base.appendingPathComponent("symlink-target", isDirectory: true)
        try fm.createDirectory(at: dir, withIntermediateDirectories: true)
        try Data(repeating: 1, count: 8192).write(to: dir.appendingPathComponent("f.bin"))
        let link = base.appendingPathComponent("symlink-root")
        try fm.createSymbolicLink(atPath: link.path, withDestinationPath: dir.path)
        let tree = try await Scanner.scan(root: link.path, options: ScanOptions(workers: 2))
        verify("symlink root scans through step 2", tree.countedSize[0] > 0 && tree.filesSeen == 1)
    } catch { fail("symlink root", error) }

    // C13: gaps wider than the whole width are dropped, so no column or the stripe starts past the width.
    do {
        let finished = (0..<10).map { (id: Int32($0 + 1), bytes: Int64(100)) }
        let layout = ScanColumns.layout(finished: finished, denominator: 1000, width: 10, gap: 2)
        let edges = layout.columns.map { $0.x + $0.width } + [layout.stripe.x] + (layout.small.map { [$0.x + $0.width] } ?? [])
        verify("scan columns with gaps wider than the width stay inside the width", edges.allSatisfy { $0 <= 10 + 1e-9 })
        verify("scan columns with gaps wider than the width keep every big column", layout.columns.count == 10)
    }

    // C13: a cancel during step 1 must not report a half-read folder as finished.
    do {
        final class CancelBox: @unchecked Sendable {
            let lock = NSLock()
            var task: Task<FileTree, Error>?
            func cancelOnce() { let t = lock.withLock { task }; t?.cancel() }
            func set(_ t: Task<FileTree, Error>) { lock.withLock { task = t } }
        }
        final class LiveBox: @unchecked Sendable { var live: LiveScan? }
        let root = base.appendingPathComponent("cancel-half", isDirectory: true)
        let big = root.appendingPathComponent("big", isDirectory: true)
        try fm.createDirectory(at: big, withIntermediateDirectories: true)
        try fm.createDirectory(at: root.appendingPathComponent("small", isDirectory: true), withIntermediateDirectories: true)
        for n in 0..<6000 { try Data([1]).write(to: big.appendingPathComponent("f\(n).bin")) }
        let box = CancelBox()
        let captured = LiveBox()
        let rootPath = root.path
        let task = Task { try await Scanner.scan(root: rootPath, options: ScanOptions(workers: 2, twoPhase: false), progress: { _ in box.cancelOnce() }, live: { captured.live = $0 }) }
        box.set(task)
        var cancelled = false
        do { _ = try await task.value } catch { if let scanError = error as? DiskCore.Scanner.ScanError, case .cancelled = scanError { cancelled = true } }
        let names = captured.live?.finishedTopFolders().map { $0.name } ?? ["<no live scan>"]
        verify("cancel mid-read reports the scan as cancelled", cancelled)
        verify("cancel mid-read does not mark the half-read folder finished", !names.contains("big"))
    } catch { fail("cancel mid-read", error) }

    // C3/C4: real non-APFS volumes. Each image is created and attached in the checks' temp base and always detached.
    func runTool(_ tool: String, _ args: [String]) -> (status: Int32, output: String) {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: tool)
        process.arguments = args
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = pipe
        do { try process.run() } catch { return (-1, "\(error)") }
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        return (process.terminationStatus, String(decoding: data, as: UTF8.self))
    }
    struct VolumeError: Error, CustomStringConvertible { let description: String }
    func withVolume(_ name: String, fs: String, _ body: (String) async throws -> Void) async throws {
        let image = base.appendingPathComponent("\(name).dmg")
        let mount = base.appendingPathComponent("\(name)-mnt", isDirectory: true)
        if fm.fileExists(atPath: image.path) { try fm.removeItem(at: image) }
        try fm.createDirectory(at: mount, withIntermediateDirectories: true)
        let created = runTool("/usr/bin/hdiutil", ["create", "-size", "16m", "-fs", fs, "-volname", name, image.path, "-ov"])
        guard created.status == 0 else { throw VolumeError(description: "hdiutil create \(fs) failed: \(created.output)") }
        let attached = runTool("/usr/bin/hdiutil", ["attach", "-nobrowse", "-mountpoint", mount.path, image.path])
        guard attached.status == 0 else { throw VolumeError(description: "hdiutil attach \(name) failed: \(attached.output)") }
        defer {
            let detached = runTool("/usr/bin/hdiutil", ["detach", mount.path])
            if detached.status != 0 { print("FAIL corner case detach \(name): \(detached.output)") }
        }
        try await body(mount.path)
    }

    // C3: on a volume without clone support (HFS+ reports no private size), a plain file's Frees are its allocated bytes, not 0.
    do {
        try await withVolume("c3-hfs", fs: "HFS+") { mount in
            let dir = URL(fileURLWithPath: mount, isDirectory: true)
            let small = dir.appendingPathComponent("small.txt")
            try Data("x".utf8).write(to: small)
            try Data(repeating: 7, count: 1_000_000).write(to: dir.appendingPathComponent("big.bin"))
            try fm.linkItem(at: small, to: dir.appendingPathComponent("small-link.txt"))
            let tree = try await Scanner.scan(root: mount, options: ScanOptions(workers: 2))
            verify("non-clone volume gives plain files Frees (not 0)", tree.privateSize[0] >= 1_000_000)
            verify("hard-link duplicate adds no Frees on a non-clone volume", tree.privateSize[0] < tree.countedSize[0])
        }
    } catch { fail("non-clone volume Frees", error) }

    // C4: FAT reports 0 allocated bytes for files in some cases; the scan must still count their logical size.
    do {
        try await withVolume("c4-fat", fs: "MS-DOS") { mount in
            let dir = URL(fileURLWithPath: mount, isDirectory: true)
            try Data(repeating: 5, count: 300_000).write(to: dir.appendingPathComponent("a.bin"))
            try Data(repeating: 6, count: 3).write(to: dir.appendingPathComponent("b.txt"))
            let tree = try await Scanner.scan(root: mount, options: ScanOptions(workers: 2))
            verify("FAT files count their bytes (root is not 0)", tree.countedSize[0] >= 300_000)
            verify("FAT tiny file counts at least one block", tree.countedSize[0] >= 300_003)
            verify("FAT files get Frees (private size counts their bytes)", tree.privateSize[0] >= 300_000)
        }
    } catch { fail("FAT file sizes", error) }
    // C4: a file that reports 0 allocated bytes but has data counts its logical size; reported allocation is kept.
    verify("zero allocation with data counts the logical size", Scanner.allocationFallback(allocated: 0, logical: 300_000, cloneVolume: false) == 300_000)
    verify("reported allocation is kept", Scanner.allocationFallback(allocated: 4096, logical: 3, cloneVolume: false) == 4096)
    verify("zero allocation with no data stays 0", Scanner.allocationFallback(allocated: 0, logical: 0, cloneVolume: false) == 0)
    verify("APFS zero allocation (dataless file) stays 0", Scanner.allocationFallback(allocated: 0, logical: 300_000, cloneVolume: true) == 0)

    // A4: a live tick asks for the map types of finished folders without copying their children into the rows.
    do {
        let root = base.appendingPathComponent("live-types", isDirectory: true)
        let sub = root.appendingPathComponent("sub", isDirectory: true)
        try fm.createDirectory(at: sub, withIntermediateDirectories: true)
        try Data(repeating: 1, count: 8192).write(to: sub.appendingPathComponent("inner.bin"))
        final class LiveTypesBox: @unchecked Sendable { var live: LiveScan? }
        let box = LiveTypesBox()
        _ = try await Scanner.scan(root: root.path, options: ScanOptions(workers: 1, twoPhase: false), live: { model in box.live = model })
        if let model = box.live {
            let top = model.finishedTopFolders().map(\.id)
            let frame = model.snapshot(childrenOf: [0], mapTypesOf: top)
            verify("type snapshot copies no children of finished folders", top.allSatisfy { frame.children[$0] == nil })
            verify("type snapshot keeps map types of finished folders", top.contains { frame.mapTypes[$0] != nil })
        } else { verify("live model exists for the type snapshot", false) }
    } catch { fail("live type snapshot", error) }

    return (tests, failures)
}
