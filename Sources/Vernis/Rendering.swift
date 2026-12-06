import AppKit
import CoreImage
import CoreImage.CIFilterBuiltins
import SwiftUI
import UniformTypeIdentifiers

/// Decodes and adjusts images once, then reuses them.
final class ImageCache: @unchecked Sendable {
    static let shared = ImageCache()
    private let cache = NSCache<NSString, NSImage>()
    private let context = CIContext(options: [.cacheIntermediates: false])

    func image(data: Data, adjustments: Adjustments) -> NSImage? {
        let key = "\(data.count)-\(data.hashValue)-\(adjustments.hashValue)" as NSString
        if let cached = cache.object(forKey: key) { return cached }
        guard let base = NSImage(data: data) else { return nil }
        let result = adjustments.isIdentity ? base : (apply(adjustments, to: data) ?? base)
        cache.setObject(result, forKey: key)
        return result
    }

    private func apply(_ a: Adjustments, to data: Data) -> NSImage? {
        guard var image = CIImage(data: data, options: [.applyOrientationProperty: true]) else { return nil }
        let extent = image.extent
        if a.exposure != 0 {
            let f = CIFilter.exposureAdjust()
            f.inputImage = image
            f.ev = Float(a.exposure)
            image = f.outputImage ?? image
        }
        if a.contrast != 1 || a.saturation != 1 {
            let f = CIFilter.colorControls()
            f.inputImage = image
            f.contrast = Float(a.contrast)
            f.saturation = Float(a.saturation)
            image = f.outputImage ?? image
        }
        if a.warmth != 0 {
            let f = CIFilter.temperatureAndTint()
            f.inputImage = image
            f.neutral = CIVector(x: 6500, y: 0)
            f.targetNeutral = CIVector(x: 6500 - a.warmth * 2500, y: 0)
            image = f.outputImage ?? image
        }
        if a.blur > 0 {
            let f = CIFilter.gaussianBlur()
            f.inputImage = image.clampedToExtent()
            f.radius = Float(a.blur)
            image = (f.outputImage ?? image).cropped(to: extent)
        }
        guard let cg = context.createCGImage(image, from: extent) else { return nil }
        return NSImage(cgImage: cg, size: extent.size)
    }
}

/// One layer, drawn at its place on the canvas.
struct LayerView: View {
    let layer: Layer

    var body: some View {
        content
            .frame(width: max(1, layer.frame.width), height: max(1, layer.frame.height))
            .clipShape(RoundedRectangle(cornerRadius: layer.isText ? 0 : layer.cornerRadius, style: .continuous))
            .compositingGroup()
            .shadow(color: layer.shadow?.color.color ?? .clear, radius: layer.shadow?.radius ?? 0, y: layer.shadow?.y ?? 0)
            .opacity(layer.opacity)
            .rotationEffect(.degrees(layer.rotation))
            .position(x: layer.frame.midX, y: layer.frame.midY)
    }

    @ViewBuilder private var content: some View {
        switch layer.content {
        case .image(let data, let adjustments):
            if let image = ImageCache.shared.image(data: data, adjustments: adjustments) {
                Image(nsImage: image).resizable().interpolation(.high).scaledToFill()
            } else {
                Color.gray.opacity(0.3)
            }
        case .text(let text, let design, let size, let weight, let color, let align):
            Text(text)
                .font(.system(size: size, weight: Self.weight(weight), design: design.design))
                .foregroundStyle(color.color)
                .multilineTextAlignment(align.alignment)
                .lineLimit(nil)
                .minimumScaleFactor(0.2)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: align.frameAlignment)
        case .shape(let kind, let fill, let stroke, let strokeWidth):
            switch kind {
            case .rectangle:
                RoundedRectangle(cornerRadius: layer.cornerRadius, style: .continuous).fill(fill.style)
                    .overlay(RoundedRectangle(cornerRadius: layer.cornerRadius, style: .continuous).strokeBorder(stroke.color, lineWidth: strokeWidth))
            case .ellipse:
                Ellipse().fill(fill.style).overlay(Ellipse().strokeBorder(stroke.color, lineWidth: strokeWidth))
            case .capsule:
                Capsule().fill(fill.style).overlay(Capsule().strokeBorder(stroke.color, lineWidth: strokeWidth))
            }
        }
    }

    static func weight(_ w: Int) -> Font.Weight {
        switch w {
        case ..<300: return .light
        case ..<500: return .regular
        case ..<600: return .medium
        case ..<700: return .semibold
        case ..<800: return .bold
        default: return .heavy
        }
    }
}

/// The whole canvas at its real size (for display and export).
struct CanvasContent: View {
    let canvas: Canvas

    var body: some View {
        ZStack(alignment: .topLeading) {
            Rectangle().fill(canvas.background.style)
            ForEach(canvas.layers.filter { !$0.hidden }) { layer in
                LayerView(layer: layer)
            }
        }
        .frame(width: canvas.width, height: canvas.height)
        .clipped()
    }
}

enum ExportFormat: String, CaseIterable, Identifiable {
    case png, jpeg
    var id: String { rawValue }
    var type: UTType { self == .png ? .png : .jpeg }
}

@MainActor
enum Exporter {
    static func render(_ canvas: Canvas, scale: CGFloat = 1) -> NSImage? {
        let renderer = ImageRenderer(content: CanvasContent(canvas: canvas))
        renderer.scale = scale
        renderer.isOpaque = canvas.background.first.a >= 1 && (canvas.background.second?.a ?? 1) >= 1
        return renderer.nsImage
    }

    static func data(_ canvas: Canvas, format: ExportFormat, scale: CGFloat = 1) -> Data? {
        guard let image = render(canvas, scale: scale),
              let tiff = image.tiffRepresentation,
              let rep = NSBitmapImageRep(data: tiff) else { return nil }
        switch format {
        case .png: return rep.representation(using: .png, properties: [:])
        case .jpeg: return rep.representation(using: .jpeg, properties: [.compressionFactor: 0.92])
        }
    }

    static func export(_ canvas: Canvas, format: ExportFormat, suggestedName: String) {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [format.type]
        panel.nameFieldStringValue = suggestedName
        panel.canCreateDirectories = true
        guard panel.runModal() == .OK, let url = panel.url else { return }
        guard let data = data(canvas, format: format) else {
            NSSound.beep()
            return
        }
        do { try data.write(to: url) } catch { NSAlert(error: error).runModal() }
    }

    static func copyToPasteboard(_ canvas: Canvas) {
        guard let data = data(canvas, format: .png) else { return }
        let pb = NSPasteboard.general
        pb.clearContents()
        pb.setData(data, forType: .png)
    }
}
