import AppKit
import SwiftUI

/// A color that can be saved (sRGB, 0…1).
struct RGBA: Codable, Hashable {
    var r: Double
    var g: Double
    var b: Double
    var a: Double

    init(_ r: Double, _ g: Double, _ b: Double, _ a: Double = 1) {
        self.r = r; self.g = g; self.b = b; self.a = a
    }

    init(hex: String) {
        var s = hex.trimmingCharacters(in: .whitespaces)
        if s.hasPrefix("#") { s.removeFirst() }
        let v = UInt64(s, radix: 16) ?? 0
        if s.count == 8 {
            self.init(Double((v >> 24) & 0xFF) / 255, Double((v >> 16) & 0xFF) / 255,
                      Double((v >> 8) & 0xFF) / 255, Double(v & 0xFF) / 255)
        } else {
            self.init(Double((v >> 16) & 0xFF) / 255, Double((v >> 8) & 0xFF) / 255, Double(v & 0xFF) / 255)
        }
    }

    init(_ color: Color) {
        let ns = NSColor(color).usingColorSpace(.sRGB) ?? .black
        self.init(Double(ns.redComponent), Double(ns.greenComponent), Double(ns.blueComponent), Double(ns.alphaComponent))
    }

    var color: Color { Color(.sRGB, red: r, green: g, blue: b, opacity: a) }

    static let white = RGBA(1, 1, 1)
    static let black = RGBA(0, 0, 0)
    static let clear = RGBA(0, 0, 0, 0)
}

/// Solid color or linear gradient.
struct Fill: Codable, Hashable {
    var first: RGBA
    var second: RGBA?
    /// Degrees, 0 = left to right, 90 = top to bottom.
    var angle: Double = 90

    static func solid(_ c: RGBA) -> Fill { Fill(first: c, second: nil) }
    static func gradient(_ a: RGBA, _ b: RGBA, angle: Double = 135) -> Fill { Fill(first: a, second: b, angle: angle) }

    var isGradient: Bool { second != nil }

    var style: AnyShapeStyle {
        guard let second else { return AnyShapeStyle(first.color) }
        let rad = angle * .pi / 180
        let dx = cos(rad) / 2, dy = sin(rad) / 2
        return AnyShapeStyle(LinearGradient(colors: [first.color, second.color],
                                            startPoint: UnitPoint(x: 0.5 - dx, y: 0.5 - dy),
                                            endPoint: UnitPoint(x: 0.5 + dx, y: 0.5 + dy)))
    }
}

struct Adjustments: Codable, Hashable {
    var exposure: Double = 0      // -2…2 EV
    var contrast: Double = 1      // 0.5…1.5
    var saturation: Double = 1    // 0…2
    var warmth: Double = 0        // -1…1
    var blur: Double = 0          // 0…30

    var isIdentity: Bool { self == Adjustments() }
}

enum TextDesign: String, Codable, CaseIterable, Identifiable {
    case standard, rounded, serif, mono
    var id: String { rawValue }

    var design: Font.Design {
        switch self {
        case .standard: return .default
        case .rounded: return .rounded
        case .serif: return .serif
        case .mono: return .monospaced
        }
    }
}

enum TextAlign: String, Codable, CaseIterable, Identifiable {
    case leading, center, trailing
    var id: String { rawValue }

    var alignment: TextAlignment {
        switch self {
        case .leading: return .leading
        case .center: return .center
        case .trailing: return .trailing
        }
    }

    var frameAlignment: Alignment {
        switch self {
        case .leading: return .leading
        case .center: return .center
        case .trailing: return .trailing
        }
    }
}

enum ShapeKind: String, Codable, CaseIterable, Identifiable {
    case rectangle, ellipse, capsule
    var id: String { rawValue }
}

enum LayerContent: Codable, Hashable {
    case image(data: Data, adjustments: Adjustments)
    case text(String, design: TextDesign, size: Double, weight: Int, color: RGBA, align: TextAlign)
    case shape(ShapeKind, fill: Fill, stroke: RGBA, strokeWidth: Double)
}

struct LayerShadow: Codable, Hashable {
    var color = RGBA(0, 0, 0, 0.35)
    var radius: Double = 20
    var y: Double = 10
}

struct Layer: Codable, Identifiable, Hashable {
    var id = UUID()
    var name: String
    var content: LayerContent
    /// Canvas coordinates (points), origin top left.
    var frame: CGRect
    var rotation: Double = 0
    var opacity: Double = 1
    var cornerRadius: Double = 0
    var shadow: LayerShadow?
    var hidden = false
    var locked = false

    var isImage: Bool { if case .image = content { return true } else { return false } }
    var isText: Bool { if case .text = content { return true } else { return false } }

    var symbol: String {
        switch content {
        case .image: return "photo"
        case .text: return "textformat"
        case .shape(let kind, _, _, _):
            switch kind {
            case .rectangle: return "rectangle"
            case .ellipse: return "circle"
            case .capsule: return "capsule"
            }
        }
    }
}

struct Canvas: Codable, Hashable {
    var width: Double
    var height: Double
    var background: Fill
    var layers: [Layer] = []

    var size: CGSize { CGSize(width: width, height: height) }

    /// Topmost visible layer under a point (ignores rotation).
    func layer(at point: CGPoint) -> Layer? {
        layers.last { !$0.hidden && $0.frame.contains(point) }
    }

    func index(of id: UUID?) -> Int? {
        guard let id else { return nil }
        return layers.firstIndex { $0.id == id }
    }

    /// A frame of the given aspect ratio, centered, fitting in a fraction of the canvas.
    func centeredFrame(aspect: CGFloat, fraction: CGFloat = 0.6) -> CGRect {
        let maxW = width * fraction, maxH = height * fraction
        var w = maxW, h = w / max(aspect, 0.01)
        if h > maxH { h = maxH; w = h * aspect }
        return CGRect(x: (width - w) / 2, y: (height - h) / 2, width: w, height: h)
    }
}

/// Canvas size presets.
struct CanvasPreset: Identifiable, Hashable {
    let id: String
    let name: String
    let size: CGSize
    let symbol: String

    static var all: [CanvasPreset] {
        [
            CanvasPreset(id: "post", name: S.presetPost, size: CGSize(width: 1080, height: 1080), symbol: "square"),
            CanvasPreset(id: "portrait", name: S.presetPortrait, size: CGSize(width: 1080, height: 1350), symbol: "rectangle.portrait"),
            CanvasPreset(id: "story", name: S.presetStory, size: CGSize(width: 1080, height: 1920), symbol: "iphone"),
            CanvasPreset(id: "appstore", name: S.presetAppStore, size: CGSize(width: 1290, height: 2796), symbol: "apps.iphone"),
            CanvasPreset(id: "macstore", name: S.presetMacStore, size: CGSize(width: 2880, height: 1800), symbol: "macbook"),
            CanvasPreset(id: "icon", name: S.presetIcon, size: CGSize(width: 1024, height: 1024), symbol: "app"),
            CanvasPreset(id: "youtube", name: S.presetThumbnail, size: CGSize(width: 1280, height: 720), symbol: "play.rectangle"),
            CanvasPreset(id: "banner", name: S.presetBanner, size: CGSize(width: 1500, height: 500), symbol: "rectangle"),
        ]
    }
}

// MARK: - Editable views of a layer's content

struct TextProps: Hashable {
    var text: String
    var design: TextDesign
    var size: Double
    var weight: Int
    var color: RGBA
    var align: TextAlign
}

struct ShapeProps: Hashable {
    var kind: ShapeKind
    var fill: Fill
    var stroke: RGBA
    var strokeWidth: Double
}

extension Layer {
    var textProps: TextProps? {
        get {
            guard case let .text(text, design, size, weight, color, align) = content else { return nil }
            return TextProps(text: text, design: design, size: size, weight: weight, color: color, align: align)
        }
        set {
            guard let p = newValue, isText else { return }
            content = .text(p.text, design: p.design, size: p.size, weight: p.weight, color: p.color, align: p.align)
        }
    }

    var shapeProps: ShapeProps? {
        get {
            guard case let .shape(kind, fill, stroke, width) = content else { return nil }
            return ShapeProps(kind: kind, fill: fill, stroke: stroke, strokeWidth: width)
        }
        set {
            guard let p = newValue, case .shape = content else { return }
            content = .shape(p.kind, fill: p.fill, stroke: p.stroke, strokeWidth: p.strokeWidth)
        }
    }

    var adjustments: Adjustments? {
        get {
            guard case let .image(_, adjustments) = content else { return nil }
            return adjustments
        }
        set {
            guard let a = newValue, case let .image(data, _) = content else { return }
            content = .image(data: data, adjustments: a)
        }
    }

    var imageData: Data? {
        guard case let .image(data, _) = content else { return nil }
        return data
    }
}

// MARK: - Geometry helpers

enum Geometry {
    /// Resizes a frame by dragging one corner; the opposite corner stays put.
    /// corner: 0 top-left, 1 top-right, 2 bottom-right, 3 bottom-left.
    static func resize(_ frame: CGRect, corner: Int, by t: CGSize, keepAspect: Bool, minSize: CGFloat = 8) -> CGRect {
        var minX = frame.minX, minY = frame.minY, maxX = frame.maxX, maxY = frame.maxY
        switch corner {
        case 0: minX += t.width; minY += t.height
        case 1: maxX += t.width; minY += t.height
        case 2: maxX += t.width; maxY += t.height
        default: minX += t.width; maxY += t.height
        }
        var w = max(minSize, maxX - minX)
        var h = max(minSize, maxY - minY)
        if keepAspect, frame.height > 0 {
            let aspect = frame.width / frame.height
            if w / h > aspect { h = w / aspect } else { w = h * aspect }
        }
        switch corner {
        case 0: return CGRect(x: frame.maxX - w, y: frame.maxY - h, width: w, height: h)
        case 1: return CGRect(x: frame.minX, y: frame.maxY - h, width: w, height: h)
        case 2: return CGRect(x: frame.minX, y: frame.minY, width: w, height: h)
        default: return CGRect(x: frame.maxX - w, y: frame.minY, width: w, height: h)
        }
    }

    /// Snaps a moved frame's center to the canvas center lines when close.
    static func snap(_ frame: CGRect, in size: CGSize, tolerance: CGFloat) -> (CGRect, vertical: Bool, horizontal: Bool) {
        var f = frame
        var v = false, h = false
        if abs(f.midX - size.width / 2) < tolerance { f.origin.x = size.width / 2 - f.width / 2; v = true }
        if abs(f.midY - size.height / 2) < tolerance { f.origin.y = size.height / 2 - f.height / 2; h = true }
        return (f, v, h)
    }
}
