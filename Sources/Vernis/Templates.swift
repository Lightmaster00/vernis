import Foundation

/// Ready-made starting points.
struct Template: Identifiable {
    let id: String
    let name: String
    let make: () -> Canvas

    static let screenName = "Screen"

    static var all: [Template] {
        [
            Template(id: "appstore", name: S.tplAppStore) { appStore() },
            Template(id: "quote", name: S.tplQuote) { quote() },
            Template(id: "event", name: S.tplEvent) { event() },
            Template(id: "icon", name: S.tplIcon) { icon() },
            Template(id: "thumbnail", name: S.tplThumbnail) { thumbnail() },
        ]
    }

    static func text(_ s: String, _ frame: CGRect, size: Double, weight: Int = 700, color: RGBA = .white,
                     design: TextDesign = .standard, align: TextAlign = .center, name: String? = nil) -> Layer {
        Layer(name: name ?? String(s.prefix(24)),
              content: .text(s, design: design, size: size, weight: weight, color: color, align: align), frame: frame)
    }

    static func shape(_ kind: ShapeKind, _ frame: CGRect, fill: Fill, radius: Double = 0, name: String) -> Layer {
        Layer(name: name, content: .shape(kind, fill: fill, stroke: .clear, strokeWidth: 0), frame: frame, cornerRadius: radius)
    }

    /// App Store screenshot: headline + phone frame with a "Screen" placeholder (drop a screenshot on it).
    static func appStore() -> Canvas {
        var c = Canvas(width: 1290, height: 2796, background: .gradient(RGBA(hex: "#4F46E5"), RGBA(hex: "#EC4899"), angle: 120))
        c.layers = [
            text(S.tplAppStoreTitle, CGRect(x: 90, y: 170, width: 1110, height: 330), size: 120, weight: 800),
            text(S.tplAppStoreSubtitle, CGRect(x: 120, y: 500, width: 1050, height: 140), size: 52, weight: 500, color: RGBA(1, 1, 1, 0.85)),
            {
                var device = shape(.rectangle, CGRect(x: 205, y: 760, width: 880, height: 1900), fill: .solid(RGBA(hex: "#111114")), radius: 130, name: "Device")
                device.shadow = LayerShadow(color: RGBA(0, 0, 0, 0.4), radius: 60, y: 30)
                return device
            }(),
            shape(.rectangle, CGRect(x: 235, y: 790, width: 820, height: 1840), fill: .solid(RGBA(1, 1, 1, 0.92)), radius: 104, name: screenName),
            shape(.capsule, CGRect(x: 545, y: 820, width: 200, height: 56), fill: .solid(RGBA(hex: "#111114")), name: "Island"),
        ]
        return c
    }

    static func quote() -> Canvas {
        var c = Canvas(width: 1080, height: 1080, background: .solid(RGBA(hex: "#F6F1E7")))
        c.layers = [
            text("“", CGRect(x: 90, y: 60, width: 200, height: 260), size: 260, weight: 800, color: RGBA(hex: "#E0457B"), design: .serif, align: .leading),
            text(S.tplQuoteText, CGRect(x: 110, y: 300, width: 860, height: 420), size: 64, weight: 600, color: RGBA(hex: "#1F1A17"), design: .serif, align: .leading),
            shape(.rectangle, CGRect(x: 110, y: 790, width: 120, height: 8), fill: .solid(RGBA(hex: "#E0457B")), radius: 4, name: "Line"),
            text(S.tplQuoteAuthor, CGRect(x: 110, y: 830, width: 860, height: 70), size: 34, weight: 500, color: RGBA(hex: "#6B6158"), align: .leading),
        ]
        return c
    }

    static func event() -> Canvas {
        var c = Canvas(width: 1080, height: 1920, background: .gradient(RGBA(hex: "#0F172A"), RGBA(hex: "#7C2D12"), angle: 90))
        c.layers = [
            shape(.ellipse, CGRect(x: 140, y: 260, width: 800, height: 800), fill: .gradient(RGBA(hex: "#F59E0B"), RGBA(hex: "#EF4444")), name: "Sun"),
            text(S.tplEventKicker, CGRect(x: 90, y: 1160, width: 900, height: 70), size: 38, weight: 600, color: RGBA(hex: "#FCD34D")),
            text(S.tplEventTitle, CGRect(x: 60, y: 1230, width: 960, height: 330), size: 150, weight: 900, design: .rounded),
            text(S.tplEventDetails, CGRect(x: 90, y: 1590, width: 900, height: 120), size: 40, weight: 500, color: RGBA(1, 1, 1, 0.8)),
        ]
        return c
    }

    static func icon() -> Canvas {
        var c = Canvas(width: 1024, height: 1024, background: .solid(.clear))
        var plate = shape(.rectangle, CGRect(x: 100, y: 100, width: 824, height: 824),
                          fill: .gradient(RGBA(hex: "#22D3EE"), RGBA(hex: "#6366F1"), angle: 120), radius: 185, name: "Plate")
        plate.shadow = LayerShadow(color: RGBA(0, 0, 0, 0.3), radius: 30, y: 16)
        c.layers = [
            plate,
            text("✦", CGRect(x: 100, y: 100, width: 824, height: 824), size: 460, weight: 700, name: "Symbol"),
        ]
        return c
    }

    static func thumbnail() -> Canvas {
        var c = Canvas(width: 1280, height: 720, background: .gradient(RGBA(hex: "#111827"), RGBA(hex: "#1F2937"), angle: 0))
        c.layers = [
            shape(.rectangle, CGRect(x: 60, y: 60, width: 18, height: 600), fill: .solid(RGBA(hex: "#FACC15")), radius: 9, name: "Bar"),
            text(S.tplThumbTitle, CGRect(x: 120, y: 150, width: 1060, height: 330), size: 110, weight: 900, align: .leading),
            text(S.tplThumbSubtitle, CGRect(x: 120, y: 500, width: 1000, height: 90), size: 44, weight: 600, color: RGBA(hex: "#FACC15"), align: .leading),
        ]
        return c
    }
}

/// Color sets that recolor a whole design at once.
struct Palette: Identifiable {
    let id: String
    let colors: [RGBA]   // background start, background end, accent, text

    static let all: [Palette] = [
        Palette(id: "Dusk", colors: [RGBA(hex: "#4F46E5"), RGBA(hex: "#EC4899"), RGBA(hex: "#FDE68A"), .white]),
        Palette(id: "Ocean", colors: [RGBA(hex: "#0EA5E9"), RGBA(hex: "#14B8A6"), RGBA(hex: "#0F172A"), .white]),
        Palette(id: "Paper", colors: [RGBA(hex: "#F6F1E7"), RGBA(hex: "#EDE4D3"), RGBA(hex: "#E0457B"), RGBA(hex: "#1F1A17")]),
        Palette(id: "Night", colors: [RGBA(hex: "#0F172A"), RGBA(hex: "#1E293B"), RGBA(hex: "#F59E0B"), .white]),
        Palette(id: "Forest", colors: [RGBA(hex: "#14532D"), RGBA(hex: "#166534"), RGBA(hex: "#BEF264"), .white]),
        Palette(id: "Mono", colors: [RGBA(hex: "#FFFFFF"), RGBA(hex: "#F3F4F6"), RGBA(hex: "#111827"), RGBA(hex: "#111827")]),
    ]

    /// Background gets colors 0–1, shapes the accent, texts the text color (images untouched).
    func apply(to canvas: Canvas) -> Canvas {
        var c = canvas
        c.background = c.background.isGradient ? .gradient(colors[0], colors[1], angle: c.background.angle) : .solid(colors[0])
        for i in c.layers.indices {
            switch c.layers[i].content {
            case .text(let s, let design, let size, let weight, _, let align):
                c.layers[i].content = .text(s, design: design, size: size, weight: weight, color: colors[3], align: align)
            case .shape(let kind, let fill, let stroke, let width):
                guard c.layers[i].name != Template.screenName else { continue }
                let newFill: Fill = fill.isGradient ? .gradient(colors[2], colors[1], angle: fill.angle) : .solid(colors[2])
                c.layers[i].content = .shape(kind, fill: newFill, stroke: stroke, strokeWidth: width)
            case .image:
                break
            }
        }
        return c
    }
}
