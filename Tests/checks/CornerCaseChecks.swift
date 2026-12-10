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
        let chain = try await Scanner.scan(root: root.path, options: ScanOptions(workers: 2, twoPhase: false))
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

    return (tests, failures)
}
