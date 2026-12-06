import XCTest
@testable import Vernis

final class DocumentTests: XCTestCase {
    func testRoundTrip() throws {
        for template in Template.all {
            let canvas = template.make()
            let data = try VernisDocument.encode(canvas)
            XCTAssertEqual(try VernisDocument.decode(data), canvas, template.id)
        }
    }

    func testImageLayerRoundTrip() throws {
        var canvas = Canvas(width: 100, height: 100, background: .solid(.white))
        canvas.layers.append(Layer(name: "img", content: .image(data: Data([1, 2, 3]), adjustments: Adjustments(exposure: 0.5)),
                                   frame: CGRect(x: 1, y: 2, width: 3, height: 4)))
        XCTAssertEqual(try VernisDocument.decode(VernisDocument.encode(canvas)), canvas)
    }
}

final class GeometryTests: XCTestCase {
    let frame = CGRect(x: 100, y: 100, width: 200, height: 100)

    func testResizeKeepsOppositeCorner() {
        let r = Geometry.resize(frame, corner: 2, by: CGSize(width: 50, height: 20), keepAspect: false)
        XCTAssertEqual(r, CGRect(x: 100, y: 100, width: 250, height: 120))
        let l = Geometry.resize(frame, corner: 0, by: CGSize(width: 50, height: 20), keepAspect: false)
        XCTAssertEqual(l.maxX, 300)
        XCTAssertEqual(l.maxY, 200)
        XCTAssertEqual(l.minX, 150)
    }

    func testResizeWithAspect() {
        let r = Geometry.resize(frame, corner: 2, by: CGSize(width: 200, height: 0), keepAspect: true)
        XCTAssertEqual(r.width / r.height, 2, accuracy: 0.001)
        XCTAssertEqual(r.width, 400)
    }

    func testMinimumSize() {
        let r = Geometry.resize(frame, corner: 2, by: CGSize(width: -500, height: -500), keepAspect: false)
        XCTAssertEqual(r.width, 8)
        XCTAssertEqual(r.height, 8)
    }

    func testSnapToCenter() {
        let moved = CGRect(x: 397, y: 10, width: 200, height: 100)
        let s = Geometry.snap(moved, in: CGSize(width: 1000, height: 1000), tolerance: 6)
        XCTAssertEqual(s.0.midX, 500)
        XCTAssertTrue(s.vertical)
        XCTAssertFalse(s.horizontal)
    }
}

final class ModelTests: XCTestCase {
    func testTextPropsRoundTrip() {
        var layer = Template.text("Hello", CGRect(x: 0, y: 0, width: 10, height: 10), size: 20)
        var props = layer.textProps!
        props.text = "World"
        props.size = 44
        layer.textProps = props
        XCTAssertEqual(layer.textProps?.text, "World")
        XCTAssertEqual(layer.textProps?.size, 44)
        XCTAssertNil(layer.shapeProps)
    }

    func testPaletteKeepsScreenPlaceholderAndImages() {
        let canvas = Template.appStore()
        let recolored = Palette.all[1].apply(to: canvas)
        let screen = recolored.layers.first { $0.name == Template.screenName }
        XCTAssertEqual(screen, canvas.layers.first { $0.name == Template.screenName })
        XCTAssertEqual(recolored.background.first, Palette.all[1].colors[0])
    }

    func testHitTestPicksTopmostVisible() {
        var canvas = Canvas(width: 100, height: 100, background: .solid(.white))
        let a = Template.shape(.rectangle, CGRect(x: 0, y: 0, width: 50, height: 50), fill: .solid(.black), name: "a")
        var b = Template.shape(.rectangle, CGRect(x: 0, y: 0, width: 50, height: 50), fill: .solid(.black), name: "b")
        canvas.layers = [a, b]
        XCTAssertEqual(canvas.layer(at: CGPoint(x: 10, y: 10))?.name, "b")
        b.hidden = true
        canvas.layers = [a, b]
        XCTAssertEqual(canvas.layer(at: CGPoint(x: 10, y: 10))?.name, "a")
        XCTAssertNil(canvas.layer(at: CGPoint(x: 90, y: 90)))
    }
}
