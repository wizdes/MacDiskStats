import Foundation
import DiskCore

// Checks for the calm scan map columns. Pure: no files, no scans.
func runScanColumnsChecks() -> (tests: Int, failures: Int) {
    var tests = 0, failures = 0
    func verify(_ name: String, _ good: Bool) {
        tests += 1
        print("\(good ? "PASS" : "FAIL") scan columns: \(name)")
        if !good { failures += 1 }
    }
    func near(_ a: Double, _ b: Double) -> Bool { abs(a - b) < 1e-9 }

    let empty = ScanColumns.layout(finished: [], denominator: 1000, width: 100)
    verify("empty input has no columns or small column", empty.columns.isEmpty && empty.small == nil)
    verify("empty input stripe fills the width", near(empty.stripe.x, 0) && near(empty.stripe.width, 100))

    let one = ScanColumns.layout(finished: [(id: 1, bytes: 250)], denominator: 1000, width: 200, gap: 0)
    verify("one folder at 25 percent sits at x 0", one.columns.count == 1 && near(one.columns[0].x, 0))
    verify("one folder at 25 percent is 25 percent of width", one.columns.count == 1 && near(one.columns[0].width, 50))
    verify("one folder keeps its id and bytes", one.columns.first?.ids == [1] && one.columns.first?.bytes == 250)

    let two = ScanColumns.layout(finished: [(id: 1, bytes: 250), (id: 2, bytes: 250)], denominator: 1000, width: 200, gap: 0)
    verify("adding a second folder keeps first column x", two.columns.count == 2 && near(two.columns[0].x, one.columns[0].x))
    verify("adding a second folder keeps first column width", two.columns.count == 2 && near(two.columns[0].width, one.columns[0].width))
    verify("second folder follows the first", two.columns.count == 2 && near(two.columns[1].x, 50) && near(two.columns[1].width, 50))

    let grow = ScanColumns.layout(finished: [(id: 1, bytes: 250), (id: 2, bytes: 250), (id: 3, bytes: 300)], denominator: 1000, width: 200, gap: 2)
    let shrunk = ScanColumns.layout(finished: [(id: 1, bytes: 250), (id: 2, bytes: 250)], denominator: 1000, width: 200, gap: 2)
    verify("growing the list keeps every earlier big column", shrunk.columns.count == 2 && grow.columns.count == 3 && zip(shrunk.columns, grow.columns).allSatisfy { near($0.x, $1.x) && near($0.width, $1.width) })

    let mixed = ScanColumns.layout(finished: [(id: 1, bytes: 400), (id: 2, bytes: 10), (id: 3, bytes: 20)], denominator: 1000, width: 100, gap: 2)
    verify("small folders form one small column", mixed.columns.count == 1 && mixed.small?.ids == [2, 3])
    verify("small column sums its share", near(mixed.small?.width ?? -1, 3) && mixed.small?.bytes == 30)
    verify("small column is pinned to the right edge", near((mixed.small?.x ?? -1) + (mixed.small?.width ?? -1), 100))
    verify("stripe sits between last big and small with gaps", near(mixed.stripe.x, 42) && near(mixed.stripe.width, 53) && near(mixed.small?.x ?? -1, mixed.stripe.x + mixed.stripe.width + 2))

    let overflow = ScanColumns.layout(finished: [(id: 1, bytes: 600), (id: 2, bytes: 600)], denominator: 1000, width: 100, gap: 0)
    verify("overflow scales columns to fit", overflow.columns.count == 2 && near(overflow.columns[0].width, 50) && near(overflow.columns[1].width, 50))
    verify("overflow stripe width is zero", near(overflow.stripe.width, 0))

    let overflowGap = ScanColumns.layout(finished: [(id: 1, bytes: 600), (id: 2, bytes: 600)], denominator: 1000, width: 100, gap: 2)
    verify("overflow with gaps still fits the width", overflowGap.columns.count == 2 && near(overflowGap.columns[0].width, 48) && near(overflowGap.columns[1].x, 50) && near(overflowGap.stripe.x + overflowGap.stripe.width, 100))

    let noDenominator = ScanColumns.layout(finished: [(id: 1, bytes: 250)], denominator: 0, width: 100)
    verify("denominator zero gives no columns and full stripe", noDenominator.columns.isEmpty && noDenominator.small == nil && near(noDenominator.stripe.x, 0) && near(noDenominator.stripe.width, 100))
    let negativeDenominator = ScanColumns.layout(finished: [(id: 1, bytes: 250)], denominator: -5, width: 100)
    verify("negative denominator gives no columns", negativeDenominator.columns.isEmpty && near(negativeDenominator.stripe.width, 100))

    let gapped = ScanColumns.layout(finished: [(id: 1, bytes: 250), (id: 2, bytes: 250)], denominator: 1000, width: 102, gap: 2)
    verify("gap separates adjacent columns", gapped.columns.count == 2 && near(gapped.columns[1].x - (gapped.columns[0].x + gapped.columns[0].width), 2))
    verify("gap keeps the stripe after the last column", near(gapped.stripe.x, 55) && near(gapped.stripe.width, 47))

    let cases: [([(id: Int32, bytes: Int64)], Int64, Double)] = [
        ([(id: 1, bytes: -10), (id: 2, bytes: 5)], 100, 50),
        ([(id: 1, bytes: 1), (id: 2, bytes: 999_999)], 1000, 0),
        ([(id: 1, bytes: 300), (id: 2, bytes: 300), (id: 3, bytes: 300), (id: 4, bytes: 300)], 1000, 10),
        ([(id: 1, bytes: 10)], 1, 3),
    ]
    var nonNegative = true
    var repeatable = true
    for (input, den, width) in cases {
        let first = ScanColumns.layout(finished: input, denominator: den, width: width, gap: 2)
        let again = ScanColumns.layout(finished: input, denominator: den, width: width, gap: 2)
        let widths = first.columns.map(\.width) + (first.small.map { [$0.width] } ?? []) + [first.stripe.width]
        if widths.contains(where: { $0 < 0 || !$0.isFinite }) || first.columns.contains(where: { $0.x < 0 }) { nonNegative = false }
        if first.columns.map(\.x) != again.columns.map(\.x) || first.columns.map(\.width) != again.columns.map(\.width) || first.stripe.width != again.stripe.width { repeatable = false }
    }
    verify("widths are never negative", nonNegative)
    verify("same input gives the same layout", repeatable)

    let gib: Int64 = 1 << 30
    let start = ScanColumns.folderScale(finishedBytes: 100 * (1 << 20), current: 0)
    verify("folder scale starts at no less than 1 GiB", start >= gib && start >= 100 * (1 << 20) * 4 / 3)
    let held = ScanColumns.folderScale(finishedBytes: gib * 3 / 4, current: gib)
    verify("folder scale unchanged while finished fits 3/4 of current", held == gib)
    let doubled = ScanColumns.folderScale(finishedBytes: gib + 1, current: gib)
    verify("folder scale doubles when finished exceeds 3/4 of current", doubled == 2 * gib)
    verify("folder scale result is at least 4/3 of finished", [gib, 3 * gib, 1 << 40].allSatisfy { bytes in
        let scale = ScanColumns.folderScale(finishedBytes: bytes, current: 0)
        return scale >= bytes * 4 / 3 && scale >= gib && scale & (scale - 1) == 0
    })
    var sequence: [Int64] = []
    var scale: Int64 = 0
    var finished: Int64 = gib
    while finished <= 1 << 40 {
        scale = ScanColumns.folderScale(finishedBytes: finished, current: scale)
        sequence.append(scale)
        finished += finished / 50 + 1
    }
    verify("folder scale is monotonic over a growing sequence", zip(sequence, sequence.dropFirst()).allSatisfy { $0 <= $1 })
    let changes = zip(sequence, sequence.dropFirst()).filter { $0 != $1 }.count
    verify("folder scale changes at most about log2 times from 1 GB to 1 TB", changes <= 11 && sequence.last! >= (1 << 40) * 4 / 3)

    return (tests, failures)
}
