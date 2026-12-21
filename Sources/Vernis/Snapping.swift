import CoreGraphics

/// Magnetic guides: while a layer moves, its edges and center stick to the canvas's edges and center
/// and to the other layers' edges and centers, when close enough.
enum Snapping {
    struct Result: Equatable {
        var frame: CGRect
        /// Where the guides are drawn, in canvas points.
        var xGuides: [CGFloat]
        var yGuides: [CGFloat]
    }

    /// The lines a moving frame can stick to.
    static func lines(canvas: CGSize, others: [CGRect]) -> (x: [CGFloat], y: [CGFloat]) {
        var x: [CGFloat] = [0, canvas.width / 2, canvas.width]
        var y: [CGFloat] = [0, canvas.height / 2, canvas.height]
        for r in others {
            x += [r.minX, r.midX, r.maxX]
            y += [r.minY, r.midY, r.maxY]
        }
        return (x, y)
    }

    /// The smallest shift (within `tolerance`) that puts one of `edges` on one of `lines`, and that line.
    static func bestShift(edges: [CGFloat], lines: [CGFloat], tolerance: CGFloat) -> (shift: CGFloat, line: CGFloat)? {
        var best: (shift: CGFloat, line: CGFloat)?
        for edge in edges {
            for line in lines {
                let d = line - edge
                if abs(d) <= tolerance, abs(d) < abs(best?.shift ?? .infinity) { best = (d, line) }
            }
        }
        return best
    }

    static func snap(_ frame: CGRect, canvas: CGSize, others: [CGRect], tolerance: CGFloat) -> Result {
        let l = lines(canvas: canvas, others: others)
        var f = frame
        var xGuides: [CGFloat] = [], yGuides: [CGFloat] = []
        if let s = bestShift(edges: [frame.minX, frame.midX, frame.maxX], lines: l.x, tolerance: tolerance) {
            f.origin.x += s.shift
            // Every line the moved frame now touches gets a guide.
            xGuides = Array(Set(l.x.filter { line in [f.minX, f.midX, f.maxX].contains { abs($0 - line) < 0.5 } })).sorted()
        }
        if let s = bestShift(edges: [frame.minY, frame.midY, frame.maxY], lines: l.y, tolerance: tolerance) {
            f.origin.y += s.shift
            yGuides = Array(Set(l.y.filter { line in [f.minY, f.midY, f.maxY].contains { abs($0 - line) < 0.5 } })).sorted()
        }
        return Result(frame: f, xGuides: xGuides, yGuides: yGuides)
    }

    enum Alignment: String, CaseIterable, Identifiable {
        case left, centerX, right, top, centerY, bottom
        var id: String { rawValue }
        var symbol: String {
            switch self {
            case .left: return "align.horizontal.left"
            case .centerX: return "align.horizontal.center"
            case .right: return "align.horizontal.right"
            case .top: return "align.vertical.top"
            case .centerY: return "align.vertical.center"
            case .bottom: return "align.vertical.bottom"
            }
        }
    }

    /// A frame moved to an edge or the center of the canvas.
    static func align(_ frame: CGRect, _ alignment: Alignment, canvas: CGSize) -> CGRect {
        var f = frame
        switch alignment {
        case .left: f.origin.x = 0
        case .centerX: f.origin.x = (canvas.width - f.width) / 2
        case .right: f.origin.x = canvas.width - f.width
        case .top: f.origin.y = 0
        case .centerY: f.origin.y = (canvas.height - f.height) / 2
        case .bottom: f.origin.y = canvas.height - f.height
        }
        return f
    }
}

extension Snapping.Alignment {
    var title: String {
        switch self {
        case .left: return S.alignLeft
        case .centerX: return S.alignCenterX
        case .right: return S.alignRight
        case .top: return S.alignTop
        case .centerY: return S.alignCenterY
        case .bottom: return S.alignBottom
        }
    }
}
