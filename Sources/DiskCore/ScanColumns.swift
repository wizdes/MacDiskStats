import Foundation

// One column of the calm scan map: the ids it stands for, their bytes, and its place on the width.
public struct ScanColumn: Sendable {
    public let ids: [Int32]
    public let bytes: Int64
    public let x: Double
    public let width: Double
    public init(ids: [Int32], bytes: Int64, x: Double, width: Double) {
        self.ids = ids; self.bytes = bytes; self.x = x; self.width = width
    }
}

// Big columns left to right, then the stripe, then the small column on the right edge.
public struct ScanColumnLayout: Sendable {
    public let columns: [ScanColumn]
    public let small: ScanColumn?
    public let stripe: (x: Double, width: Double)
    public init(columns: [ScanColumn], small: ScanColumn?, stripe: (x: Double, width: Double)) {
        self.columns = columns; self.small = small; self.stripe = stripe
    }
}

public enum ScanColumns {
    // Denominator for a folder scan with no known total. Keeps `current` while the finished
    // bytes still fit in 3/4 of it; otherwise doubles it (a power-of-two multiple of 1 GiB)
    // until it is at least 4/3 of the finished bytes. It never shrinks.
    public static func folderScale(finishedBytes: Int64, current: Int64) -> Int64 {
        let gib: Int64 = 1 << 30
        let finished = max(0, finishedBytes)
        if current > 0 && finished <= current * 3 / 4 { return current }
        let target = finished * 4 / 3
        var scale = gib
        while scale < target { scale *= 2 }
        return scale
    }

    // Pure and deterministic. A big folder keeps the same x and width as long as the
    // finished bytes still fit under the denominator, so new finished folders never move it.
    public static func layout(finished: [(id: Int32, bytes: Int64)], denominator: Int64, width: Double, smallFraction: Double = 0.04, gap: Double = 2) -> ScanColumnLayout {
        let width = max(0, width.isFinite ? width : 0)
        let gap = max(0, gap.isFinite ? gap : 0)
        guard denominator > 0 else {
            return ScanColumnLayout(columns: [], small: nil, stripe: (x: 0, width: width))
        }
        let sizes = finished.map { max(0, $0.bytes) }
        let total = sizes.reduce(Int64(0), &+)
        let effective = max(denominator, total)
        let scale = width / Double(effective)

        var bigs: [(ids: [Int32], bytes: Int64)] = []
        var smallIDs: [Int32] = []
        var smallBytes: Int64 = 0
        for (index, item) in finished.enumerated() {
            let bytes = sizes[index]
            if Double(bytes) / Double(effective) >= smallFraction {
                bigs.append((ids: [item.id], bytes: bytes))
            } else {
                smallIDs.append(item.id)
                smallBytes += bytes
            }
        }
        let hasSmall = !smallIDs.isEmpty
        let gapCount = Double(bigs.count + (hasSmall ? 1 : 0))
        // When the gaps alone are wider than the width, they are dropped so no column starts past it.
        let usedGap = gapCount * gap <= width ? gap : 0
        let gapTotal = gapCount * usedGap

        // Columns fit when their share plus the gaps is within the width.
        let overflow = total > denominator || Double(total) / Double(denominator) * width + gapTotal > width
        var bigWidths: [Double] = bigs.map { Double($0.bytes) * scale }
        var smallWidth = Double(smallBytes) * scale
        var stripeWidth = max(0, width - bigWidths.reduce(0, +) - smallWidth - gapTotal)
        if overflow {
            // Scale everything so it fills the width minus the gaps; the stripe closes to 0.
            let space = max(0, width - gapTotal)
            let shrink = total > 0 ? space / Double(total) : 0
            bigWidths = bigs.map { Double($0.bytes) * shrink }
            smallWidth = Double(smallBytes) * shrink
            stripeWidth = 0
        }

        var columns: [ScanColumn] = []
        var x: Double = 0
        for (index, big) in bigs.enumerated() {
            if index > 0 { x += usedGap }
            columns.append(ScanColumn(ids: big.ids, bytes: big.bytes, x: x, width: bigWidths[index]))
            x += bigWidths[index]
        }
        if !bigs.isEmpty { x += usedGap }
        let stripe = (x: x, width: stripeWidth)
        var small: ScanColumn?
        if hasSmall {
            let smallX = width - smallWidth
            small = ScanColumn(ids: smallIDs, bytes: smallBytes, x: smallX, width: smallWidth)
        }
        return ScanColumnLayout(columns: columns, small: small, stripe: stripe)
    }
}
