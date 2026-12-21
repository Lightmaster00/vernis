import AppKit

/// The screenshot sizes App Store Connect asks for, to export one design in all of them at once.
struct StoreSize: Equatable, Identifiable {
    let name: String
    let width: Int
    let height: Int
    var id: String { "\(name) \(width)x\(height)" }
    var aspect: CGFloat { CGFloat(width) / CGFloat(height) }
    var fileSuffix: String { "\(name.replacingOccurrences(of: " ", with: "-")) \(width)x\(height)" }
}

enum StoreSizes {
    static let iPhonePortrait = [
        StoreSize(name: "iPhone 6.9", width: 1320, height: 2868),
        StoreSize(name: "iPhone 6.7", width: 1290, height: 2796),
        StoreSize(name: "iPhone 6.5", width: 1284, height: 2778),
        StoreSize(name: "iPhone 5.5", width: 1242, height: 2208),
    ]
    static let iPadPortrait = [
        StoreSize(name: "iPad 13", width: 2064, height: 2752),
        StoreSize(name: "iPad 12.9", width: 2048, height: 2732),
    ]
    static let mac = [
        StoreSize(name: "Mac", width: 2880, height: 1800),
        StoreSize(name: "Mac", width: 2560, height: 1600),
        StoreSize(name: "Mac", width: 1440, height: 900),
        StoreSize(name: "Mac", width: 1280, height: 800),
    ]

    static func turned(_ list: [StoreSize]) -> [StoreSize] { list.map { StoreSize(name: $0.name, width: $0.height, height: $0.width) } }

    /// The family a design is made for, from its shape: a tall portrait is an iPhone, a squarer one an iPad;
    /// a wide landscape is a Mac (or a turned iPhone when very wide), a squarer one a turned iPad.
    static func targets(for size: CGSize) -> [StoreSize] {
        guard size.width > 0, size.height > 0 else { return [] }
        let ratio = max(size.width, size.height) / min(size.width, size.height)
        if size.height >= size.width {
            return ratio >= 1.6 ? iPhonePortrait : iPadPortrait
        }
        if ratio >= 1.9 { return turned(iPhonePortrait) }
        return ratio >= 1.45 ? mac : turned(iPadPortrait)
    }

    /// Where the design goes in a target: it fills it when the shapes are close (a sliver is cut),
    /// else it fits inside and the canvas's color fills the rest, so nothing important is lost.
    static func placement(source: CGSize, target: CGSize) -> CGRect {
        let fill = max(target.width / source.width, target.height / source.height)
        let fit = min(target.width / source.width, target.height / source.height)
        let close = abs(source.width / source.height - target.width / target.height) / (target.width / target.height) < 0.03
        let s = close ? fill : fit
        let w = source.width * s, h = source.height * s
        return CGRect(x: (target.width - w) / 2, y: (target.height - h) / 2, width: w, height: h)
    }

    /// One PNG per size, without transparency (App Store Connect refuses it).
    @MainActor
    static func render(_ canvas: Canvas, to target: StoreSize) -> Data? {
        let scale = CGFloat(max(target.width, target.height)) / max(canvas.width, canvas.height) * 1.05
        guard let image = Exporter.render(canvas, scale: max(1, scale)),
              let cg = image.cgImage(forProposedRect: nil, context: nil, hints: nil),
              let ctx = CGContext(data: nil, width: target.width, height: target.height, bitsPerComponent: 8, bytesPerRow: 0,
                                  space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue) else { return nil }
        let bg = canvas.background.first
        ctx.setFillColor(CGColor(srgbRed: bg.r, green: bg.g, blue: bg.b, alpha: 1))
        ctx.fill(CGRect(x: 0, y: 0, width: target.width, height: target.height))
        ctx.interpolationQuality = .high
        ctx.draw(cg, in: placement(source: canvas.size, target: CGSize(width: target.width, height: target.height)))
        guard let out = ctx.makeImage() else { return nil }
        return NSBitmapImageRep(cgImage: out).representation(using: .png, properties: [:])
    }

    /// Asks for a folder, then writes every size of the design's family there.
    @MainActor
    static func exportAll(_ canvas: Canvas, baseName: String) {
        let targets = targets(for: canvas.size)
        guard !targets.isEmpty else { return }
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.canCreateDirectories = true
        panel.prompt = S.exportHere
        panel.message = S.storeSizesMessage(targets.map { "\($0.width)×\($0.height)" }.joined(separator: ", "))
        guard panel.runModal() == .OK, let folder = panel.url else { return }
        var failed = 0
        for target in targets {
            let url = folder.appendingPathComponent("\(baseName) — \(target.fileSuffix).png")
            if let data = render(canvas, to: target), (try? data.write(to: url, options: .atomic)) != nil { continue }
            failed += 1
        }
        if failed > 0 {
            let alert = NSAlert()
            alert.messageText = S.storeSizesFailed(failed)
            alert.runModal()
        } else {
            NSWorkspace.shared.activateFileViewerSelecting([folder])
        }
    }
}
