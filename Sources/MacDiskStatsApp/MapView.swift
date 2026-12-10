import AppKit
import DiskCore

@MainActor final class MapView: NSView {
    var onSelect: ((Int32) -> Void)?
    var onHover: ((Int32?) -> Void)?
    var onDoubleClick: ((Int32) -> Void)?
    var onContextMenu: ((Int32) -> NSMenu?)?
    var onResize: (() -> Void)?
    var layoutData: TreemapLayout? { didSet { updateFrame() } }
    var selectedNode: Int32? { didSet { updateFrame() } }
    private let imageLayer = CALayer()
    private let previewLayer = CALayer()
    private var previewBoxes: [(CGRect, Int32)] = []
    private var columnsActive = false
    private var finalPending = false
    private var fadePending = false
    var hasPreview: Bool { !previewBoxes.isEmpty || columnsActive }
    var showsColumns: Bool { columnsActive }
    private let frameLayer = CAShapeLayer()
    private var area: NSTrackingArea?
    var dark = false { didSet { layer?.backgroundColor = Tokens.mapBackground(dark).cgColor; updateFrame() } }

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        layer?.masksToBounds = true
        layer?.addSublayer(imageLayer)
        layer?.addSublayer(previewLayer)
        layer?.addSublayer(frameLayer)
        layer?.backgroundColor = Tokens.mapBackground(false).cgColor
        imageLayer.contentsGravity = .resize
        setAccessibilityRole(.image)
        setAccessibilityLabel("Disk map")
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) is unavailable") }
    override var isFlipped: Bool { true }
    override func layout() {
        super.layout()
        imageLayer.frame = bounds
        previewLayer.frame = bounds
        frameLayer.frame = bounds
        updateFrame()
        onResize?()
    }
    override func updateTrackingAreas() {
        if let area { removeTrackingArea(area) }
        area = NSTrackingArea(rect: bounds, options: [.mouseMoved, .mouseEnteredAndExited, .activeAlways], owner: self)
        if let area { addTrackingArea(area) }
        super.updateTrackingAreas()
    }
    func show(_ rgba: [UInt8], width: Int, height: Int) {
        guard width > 0, height > 0 else { imageLayer.contents = nil; return }
        let data = Data(rgba)
        guard let provider = CGDataProvider(data: data as CFData),
              let image = CGImage(width: width, height: height, bitsPerComponent: 8, bitsPerPixel: 32,
                                  bytesPerRow: width * 4, space: CGColorSpaceCreateDeviceRGB(),
                                  bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.last.rawValue),
                                  provider: provider, decode: nil, shouldInterpolate: false, intent: .defaultIntent) else { return }
        CATransaction.begin(); CATransaction.setDisableActions(true)
        if finalPending {
            finalPending = false
            if fadePending {
                let fade = CATransition()
                fade.type = .fade
                fade.duration = Tokens.columnFadeDuration
                imageLayer.add(fade, forKey: "crossfade")
            }
            columnsActive = false
        }
        imageLayer.contents = image
        if !columnsActive { previewLayer.sublayers = nil; previewBoxes = [] }
        imageLayer.contentsScale = window?.backingScaleFactor ?? 1
        CATransaction.commit()
    }
    /// Arms a one-time fade (skipped under Reduce Motion) to the final map; the next `show` removes the column layers.
    func crossfadeToFinal() {
        finalPending = true
        fadePending = !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
    }
    func clearPreview() { previewLayer.sublayers = nil; previewBoxes = []; columnsActive = false }
    /// Calm scanning view: one column per finished folder (its own treemap image), a small column for the
    /// rest of the finished folders, and a striped "still to read" block with two centred lines.
    func showColumns(_ layout: ScanColumnLayout, images: [Int32: CGImage], names: [Int32: String], sizes: [Int32: String],
                     stripeTitle: String, stripeDetail: String, smallLabel: String?) {
        guard bounds.width > 0, bounds.height > 0 else { return }
        let scale = window?.backingScaleFactor ?? 1
        let height = bounds.height
        func title(_ id: Int32) -> String? {
            guard let name = names[id] else { return nil }
            guard let size = sizes[id] else { return name }
            return name + Tokens.statusSeparator + size
        }
        var layers: [CALayer] = []
        var boxes: [(CGRect, Int32)] = []
        func addColumn(_ column: ScanColumn, label: String?) {
            guard let id = column.ids.first, column.width > 1 else { return }
            let full = CGRect(x: CGFloat(column.x), y: 0, width: CGFloat(column.width), height: height)
            // A 1 pt gap between neighbouring columns: each frame is inset by half a point per side.
            layers.append(columnLayer(frame: full.insetBy(dx: 0.5, dy: 0), image: images[id], label: label, scale: scale))
            boxes.append((full, id))
        }
        for column in layout.columns { addColumn(column, label: column.ids.first.flatMap(title)) }
        if let small = layout.small { addColumn(small, label: smallLabel) }
        if layout.stripe.width > 0 {
            let frame = CGRect(x: CGFloat(layout.stripe.x), y: 0, width: CGFloat(layout.stripe.width), height: height)
            layers.append(stripeLayer(frame: frame, title: stripeTitle, detail: stripeDetail, scale: scale))
        }
        CATransaction.begin(); CATransaction.setDisableActions(true)
        imageLayer.contentsScale = scale
        previewLayer.sublayers = layers
        previewBoxes = boxes
        columnsActive = true
        CATransaction.commit()
    }
    private func columnLayer(frame: CGRect, image: CGImage?, label: String?, scale: CGFloat) -> CALayer {
        let block = CALayer()
        block.frame = frame
        block.masksToBounds = true
        block.backgroundColor = Tokens.liveFolder(dark).cgColor
        block.contents = image
        block.contentsGravity = .resize
        block.contentsScale = scale
        if let label, !label.isEmpty {
            // White with a shadow only over a coloured image; a column with no image yet gets the stripe ink.
            let text: CATextLayer
            if image != nil {
                text = textLayer(label, font: Tokens.columnLabelFont, color: .white, scale: scale)
                text.shadowColor = NSColor.black.cgColor
                text.shadowOpacity = 0.55
                text.shadowRadius = 2
                text.shadowOffset = CGSize(width: 0, height: -1)
            } else {
                text = textLayer(label, font: Tokens.columnLabelFont, color: Tokens.stripeTitleInk(dark), scale: scale)
            }
            let inset = Tokens.columnLabelInset, line = Tokens.columnLabelHeight
            if frame.width >= Tokens.columnLabelMinWidth {
                text.frame = CGRect(x: inset, y: frame.height - inset - line, width: frame.width - 2 * inset, height: line)
            } else {
                // Narrow column: rotated 90 degrees, reading upward along the bottom-left.
                let length = frame.height - 2 * inset
                text.bounds = CGRect(x: 0, y: 0, width: max(0, length), height: line)
                text.position = CGPoint(x: inset + line / 2, y: inset + length / 2)
                text.transform = CATransform3DMakeRotation(.pi / 2, 0, 0, 1)
            }
            block.addSublayer(text)
        }
        return block
    }
    private var stripeCache: (key: String, image: CGImage?)?
    private func stripeLayer(frame: CGRect, title: String, detail: String, scale: CGFloat) -> CALayer {
        let block = CALayer()
        block.frame = frame
        block.masksToBounds = true
        block.contents = stripeImage(size: frame.size, scale: scale)
        block.contentsScale = scale
        guard frame.width >= Tokens.stripeMinTextWidth else { return block }
        let mid = frame.height / 2
        let titleLayer = textLayer(title, font: Tokens.stripeTitleFont, color: Tokens.stripeTitleInk(dark), scale: scale)
        titleLayer.alignmentMode = .center
        // The map view is flipped (y grows down), so the title sits above the middle and the detail below it.
        titleLayer.frame = CGRect(x: 0, y: mid - 2 - Tokens.stripeTitleHeight, width: frame.width, height: Tokens.stripeTitleHeight)
        let detailLayer = textLayer(detail, font: Tokens.stripeDetailFont, color: Tokens.stripeDetailInk(dark), scale: scale)
        detailLayer.alignmentMode = .center
        detailLayer.frame = CGRect(x: 0, y: mid + 2, width: frame.width, height: Tokens.stripeDetailHeight)
        block.addSublayer(titleLayer)
        block.addSublayer(detailLayer)
        return block
    }
    private func textLayer(_ text: String, font: NSFont, color: NSColor, scale: CGFloat) -> CATextLayer {
        let layer = CATextLayer()
        layer.string = text
        layer.font = font
        layer.fontSize = font.pointSize
        layer.foregroundColor = color.cgColor
        layer.truncationMode = .end
        layer.isWrapped = false
        layer.contentsScale = scale
        return layer
    }
    /// The 45-degree stripe pattern, drawn once per size, scale and appearance; a tick only updates the text layers.
    private func stripeImage(size: CGSize, scale: CGFloat) -> CGImage? {
        let key = "\(size.width)x\(size.height)@\(scale)|\(dark)"
        if let stripeCache, stripeCache.key == key { return stripeCache.image }
        let image = makeStripeImage(size: size, scale: scale)
        stripeCache = (key: key, image: image)
        return image
    }
    private func makeStripeImage(size: CGSize, scale: CGFloat) -> CGImage? {
        let width = Int((size.width * scale).rounded(.up)), height = Int((size.height * scale).rounded(.up))
        guard width > 0, height > 0,
              let context = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
                                      space: CGColorSpaceCreateDeviceRGB(),
                                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        context.setFillColor(Tokens.liveStripeBase(dark).cgColor)
        context.fill(CGRect(x: 0, y: 0, width: width, height: height))
        context.setStrokeColor(Tokens.liveStripeLine(dark).cgColor)
        context.setLineWidth(Tokens.liveStripeLineWidth * scale)
        let step = Tokens.liveStripeSpacing * scale
        let h = CGFloat(height)
        var c = -h
        while c < CGFloat(width) {
            context.move(to: CGPoint(x: c, y: 0))
            context.addLine(to: CGPoint(x: c + h, y: h))
            c += step
        }
        context.strokePath()
        return context.makeImage()
    }
    func showPreview(rows: [LiveNode], children: [Int32: [LiveNode]], extensions: [ExtensionTotal], mapTypes: [Int32: [ExtensionTotal]], remainder: Int64) {
        guard bounds.width > 0, bounds.height > 0 else { return }
        let visible = Array(rows.filter { $0.bytes > 0 || $0.isDirectory }.prefix(Tokens.livePreviewLimit))
        guard !visible.isEmpty || remainder > 0 else { clearPreview(); return }
        func visibleBytes(_ item: LiveNode) -> Int64 { max(item.bytes, mapTypes[item.id]?.reduce(0) { $0 + $1.bytes } ?? 0, 1) }
        let sum = visible.reduce(Double(remainder)) { $0 + Double(visibleBytes($1)) }
        let colors = Dictionary(extensions.enumerated().map { ($0.element.name, $0.offset) }, uniquingKeysWith: { first, _ in first })
        var x: CGFloat = 0
        var boxes: [(CGRect, Int32)] = []
        var layers: [CALayer] = []
        CATransaction.begin(); CATransaction.setDisableActions(true)
        for item in visible {
            let width = bounds.width * CGFloat(Double(visibleBytes(item)) / max(1, sum))
            let rect = CGRect(x: x, y: 0, width: max(0, width), height: bounds.height)
            let folder = cushion(rect: rect, color: item.isDirectory ? Tokens.liveFolder(dark) : Tokens.color(for: colors[item.extensionName] ?? -1, dark: dark), sizing: item.isSizing)
            layers.append(folder)
            if item.isDirectory {
                let contents = children[item.id] ?? []
                let direct = contents.filter { !$0.isDirectory && $0.bytes > 0 }.map { (name: $0.extensionName, bytes: $0.bytes) }
                let items = Array((mapTypes[item.id]?.map { (name: $0.name, bytes: $0.bytes) } ?? direct).prefix(Tokens.liveTypeLimit))
                let known = items.reduce(Double(0)) { $0 + Double($1.bytes) }
                if known > 0 {
                    var y: CGFloat = 0
                    for child in items {
                        let height = rect.height * CGFloat(Double(child.bytes) / known)
                        let childRect = CGRect(x: rect.minX + Tokens.liveBoxGap, y: y + Tokens.liveBoxGap,
                                               width: max(0, rect.width - 2 * Tokens.liveBoxGap), height: max(0, height - 2 * Tokens.liveBoxGap))
                        if childRect.width > Tokens.liveMinimumBoxSide && childRect.height > Tokens.liveMinimumBoxSide {
                            layers.append(cushion(rect: childRect, color: Tokens.color(for: colors[child.name] ?? -1, dark: dark), sizing: false))
                        }
                        y += height
                    }
                }
            }
            boxes.append((rect, item.id))
            x += width
        }
        if remainder > 0 {
            layers.append(cushion(rect: CGRect(x: x, y: 0, width: max(0, bounds.width - x), height: bounds.height), color: Tokens.liveFolder(dark), sizing: false))
        }
        previewLayer.sublayers = layers
        previewBoxes = boxes
        columnsActive = false
        CATransaction.commit()
    }
    private func cushion(rect: CGRect, color: NSColor, sizing: Bool) -> CALayer {
        let layer = CAGradientLayer()
        layer.type = .radial
        layer.startPoint = Tokens.liveGradientStart
        layer.endPoint = Tokens.liveGradientEnd
        layer.frame = rect.insetBy(dx: Tokens.liveBoxGap / 2, dy: Tokens.liveBoxGap / 2)
        layer.cornerRadius = Tokens.liveBoxRadius
        layer.masksToBounds = true
        let highlight = color.blended(withFraction: Tokens.liveCushionHighlight, of: .white) ?? color
        let shade = color.blended(withFraction: Tokens.liveCushionShade, of: .black) ?? color
        layer.colors = [highlight.cgColor, color.cgColor, shade.cgColor]
        layer.opacity = sizing ? Tokens.liveSizingOpacity : 1
        if sizing && !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion {
            let shimmer = CABasicAnimation(keyPath: "opacity")
            shimmer.fromValue = Tokens.liveShimmerLow
            shimmer.toValue = Tokens.liveSizingOpacity
            shimmer.duration = Tokens.liveShimmerDuration
            shimmer.autoreverses = true
            shimmer.repeatCount = .infinity
            layer.add(shimmer, forKey: "sizing")
        }
        return layer
    }
    func showPreview(_ totals: [(path: String, bytes: Int64)], root: String) {
        let folders = totals.filter { item in
            let relative = root == "/" ? String(item.path.dropFirst()) : String(item.path.dropFirst(root.count + 1))
            return item.bytes > 0 && !relative.contains("/")
        }.sorted { $0.bytes > $1.bytes }.prefix(24)
        let sum = folders.reduce(Int64(0)) { $0 + $1.bytes }
        guard sum > 0, bounds.width > 0, bounds.height > 0 else { return }
        CATransaction.begin(); CATransaction.setDisableActions(true)
        var x: CGFloat = 0
        previewLayer.sublayers = folders.enumerated().map { index, item in
            let block = CALayer()
            let width = index == folders.count - 1 ? bounds.width - x : bounds.width * CGFloat(item.bytes) / CGFloat(sum)
            block.frame = CGRect(x: x, y: 0, width: max(0, width), height: bounds.height)
            block.backgroundColor = NSColor(calibratedHue: CGFloat((index * 37) % 100) / 100, saturation: dark ? 0.33 : 0.26, brightness: dark ? 0.39 : 0.79, alpha: 1).cgColor
            block.borderColor = Tokens.mapBackground(dark).cgColor
            block.borderWidth = 1
            x += width
            return block
        }
        CATransaction.commit()
    }
    private func hit(_ point: NSPoint) -> Int32? {
        if layoutData == nil { return previewBoxes.first { $0.0.contains(point) }?.1 }
        guard let layoutData, bounds.width > 0, bounds.height > 0 else { return nil }
        let x = Int(point.x / bounds.width * CGFloat(layoutData.width))
        let y = Int(point.y / bounds.height * CGFloat(layoutData.height))
        return layoutData.hitTest(x: x, y: y)
    }
    override func mouseMoved(with event: NSEvent) { onHover?(hit(convert(event.locationInWindow, from: nil))) }
    override func mouseExited(with event: NSEvent) { onHover?(nil) }
    override func mouseDown(with event: NSEvent) {
        guard let node = hit(convert(event.locationInWindow, from: nil)) else { return }
        if event.clickCount > 1 { onDoubleClick?(node) } else { onSelect?(node) }
    }
    override func menu(for event: NSEvent) -> NSMenu? {
        guard let node = hit(convert(event.locationInWindow, from: nil)) else { return nil }
        onSelect?(node)
        return onContextMenu?(node)
    }
    private func updateFrame() {
        guard let selectedNode, let layoutData, let box = layoutData.rect(of: selectedNode),
              layoutData.width > 0, layoutData.height > 0 else { frameLayer.path = nil; return }
        let sx = bounds.width / CGFloat(layoutData.width), sy = bounds.height / CGFloat(layoutData.height)
        let rect = NSRect(x: CGFloat(box.x) * sx + Tokens.mapFrameInset,
                          y: bounds.height - CGFloat(box.y + box.height) * sy + Tokens.mapFrameInset,
                          width: max(0, CGFloat(box.width) * sx - 2 * Tokens.mapFrameInset),
                          height: max(0, CGFloat(box.height) * sy - 2 * Tokens.mapFrameInset))
        frameLayer.path = CGPath(rect: rect, transform: nil)
        frameLayer.fillColor = nil
        frameLayer.strokeColor = Tokens.frame(dark).cgColor
        frameLayer.lineWidth = Tokens.mapFrameWidth
        frameLayer.shadowColor = Tokens.frameShadow(dark).cgColor
        let touchesBoundary = box.x <= 0 || box.y <= 0 || box.x + box.width >= layoutData.width || box.y + box.height >= layoutData.height
        frameLayer.shadowOpacity = touchesBoundary ? 0 : 1
        frameLayer.shadowRadius = Tokens.mapFrameWidth
    }

    func selectionFrameBounds() -> CGRect? { frameLayer.path?.boundingBox }
}
