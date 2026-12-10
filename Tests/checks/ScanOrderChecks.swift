import Foundation
import Darwin
import DiskCore

private final class ScanOrderBox: @unchecked Sendable {
    private let lock = NSLock()
    private var live: LiveScan?
    private var early: (folderNil: Bool, readingNil: Bool)?
    func set(_ value: LiveScan) { lock.withLock { live = value } }
    func get() -> LiveScan? { lock.withLock { live } }
    func setEarly(_ value: (folderNil: Bool, readingNil: Bool)) { lock.withLock { early = value } }
    func getEarly() -> (folderNil: Bool, readingNil: Bool)? { lock.withLock { early } }
}

@MainActor func runScanOrderChecks(base: URL) async -> (tests: Int, failures: Int) {
    let fm = FileManager.default
    var tests = 0, failures = 0
    func verify(_ name: String, _ good: Bool) {
        tests += 1
        print("\(good ? "PASS" : "FAIL") scan order: \(name)")
        if !good { failures += 1 }
    }
    do {
        let root = base.appendingPathComponent("scan-order", isDirectory: true)
        for top in ["alpha", "bravo", "charlie", "delta"] {
            for sub in ["x", "y/deep"] {
                let dir = root.appendingPathComponent(top).appendingPathComponent(sub, isDirectory: true)
                try fm.createDirectory(at: dir, withIntermediateDirectories: true)
                try Data(repeating: 1, count: 8192 * (sub.count + top.count)).write(to: dir.appendingPathComponent("f.bin"))
            }
        }
        try Data(repeating: 2, count: 4096).write(to: root.appendingPathComponent("loose.bin"))

        let box = ScanOrderBox()
        let tree = try await Scanner.scan(root: root.path, options: ScanOptions(workers: 1, twoPhase: false), live: { model in
            box.set(model)
            box.setEarly((folderNil: model.folderTree(of: 0, typeOrder: []) == nil, readingNil: model.readingTopFolder() == nil))
        }, focusTopFolders: true)
        guard let live = box.get() else { throw NSError(domain: "scan-order", code: 1) }
        verify("unfinished root gives no folder tree at scan start", box.getEarly()?.folderNil == true)
        verify("nothing reading before the first folder is discovered", box.getEarly()?.readingNil == true)

        let finished = live.finishedTopFolders()
        let discovered = live.children(of: 0).filter { $0.isDirectory }.map { $0.id }
        verify("four top folders finished", finished.count == 4)
        verify("finish order matches discovery order with one worker", finished.map { $0.id } == discovered)
        verify("finished folders numbered 0 to 3", finished.map { $0.order } == [0, 1, 2, 3])
        verify("finished folders have no pending work", finished.allSatisfy { live.node($0.id)?.isSizing == false })
        verify("loose root file is not a top folder", !finished.contains { $0.name == "loose.bin" })
        verify("nothing reading after the scan", live.readingTopFolder() == nil)
        verify("finished count is cheap and matches the list", live.finishedTopFolderCount == finished.count)
        let frame = live.snapshot(childrenOf: [0])
        verify("snapshot finished list matches finishedTopFolders", frame.finished.map { $0.id } == finished.map { $0.id } && frame.finished.map { $0.name } == finished.map { $0.name })
        verify("snapshot names bin as the top type", frame.topTypeNames.first == "bin")
        verify("snapshot type names are unique", Set(frame.topTypeNames).count == frame.topTypeNames.count && frame.topTypeNames.count <= 6)

        for folder in finished {
            guard let sub = live.folderTree(of: folder.id, typeOrder: ["bin"]),
                  let index = tree.parent.indices.first(where: { tree.path(of: Int32($0)) == sub.rootPath }) else {
                verify("folder tree for \(folder.name) matches whole scan", false)
                continue
            }
            verify("folder tree sizes match whole scan for \(folder.name)", sub.countedSize[0] == tree.countedSize[index] && sub.fileCount[0] == tree.fileCount[index])
            verify("folder tree puts typeOrder first for \(folder.name)", sub.extensions.first?.name == "bin")
        }

        let flat = try await Scanner.scan(root: root.path, options: ScanOptions(workers: 1, twoPhase: false), focusTopFolders: false)
        verify("focus off gives the same total size", flat.countedSize[0] == tree.countedSize[0])
        verify("focus off gives the same file count", flat.fileCount[0] == tree.fileCount[0])

        let wide = base.appendingPathComponent("scan-order-wide", isDirectory: true)
        try fm.createDirectory(at: wide, withIntermediateDirectories: true)
        for i in 0..<20_000 { try fm.createDirectory(at: wide.appendingPathComponent("d\(i)"), withIntermediateDirectories: false) }
        let wideBox = ScanOrderBox()
        let poke = Task<Bool, Error> {
            for _ in 0..<5_000 {
                if let model = wideBox.get(), let reading = model.readingTopFolder() {
                    model.prioritize(reading.id)
                    return true
                }
                try await Task.sleep(nanoseconds: 1_000_000)
            }
            return false
        }
        let started = Date()
        let wideTree = try await Scanner.scan(root: wide.path, options: ScanOptions(workers: 4, twoPhase: false), live: { model in wideBox.set(model) }, focusTopFolders: true)
        let elapsed = Date().timeIntervalSince(started)
        let prioritized = try await poke.value
        verify("20000 empty folders all counted", wideTree.dirsSeen == 20_001)
        verify("prioritize ran during the scan", prioritized)
        verify("20000 folders scan under 5 s with focus and prioritize (\(String(format: "%.2f", elapsed)) s)", elapsed < 5)
    } catch {
        failures += 1
        print("FAIL scan order setup: \(error)")
    }
    return (tests, failures)
}
