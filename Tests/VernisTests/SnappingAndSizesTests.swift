import XCTest
@testable import Vernis

final class SnappingAndSizesTests: XCTestCase {
    let canvas = CGSize(width: 1000, height: 800)

    func testSticksToAnotherLayersEdgeAndShowsTheGuide() {
        let other = CGRect(x: 600, y: 100, width: 150, height: 100)
        // Left edge 4 pt right of the other's left edge.
        let r = Snapping.snap(CGRect(x: 604, y: 420, width: 100, height: 50), canvas: canvas, others: [other], tolerance: 6)
        XCTAssertEqual(r.frame.minX, 600)
        XCTAssertEqual(r.xGuides, [600])
        XCTAssertEqual(r.frame.minY, 420, "nothing close vertically")
        XCTAssertEqual(r.yGuides, [])
    }

    func testCanvasCenterSticksAndTheClosestLineWins() {
        // Center 3 pt from the canvas center, and left edge 3 pt from a layer's right edge: both line up.
        let left = CGRect(x: 440, y: 0, width: 10, height: 10)
        let a = Snapping.snap(CGRect(x: 453, y: 300, width: 100, height: 50), canvas: canvas, others: [left], tolerance: 6)
        XCTAssertEqual(a.frame.midX, 500)
        XCTAssertEqual(a.xGuides, [450, 500])
        // A line 2 pt away beats one 3 pt away.
        let near = CGRect(x: 455, y: 0, width: 10, height: 10)
        let b = Snapping.snap(CGRect(x: 453, y: 300, width: 100, height: 50), canvas: canvas, others: [near], tolerance: 6)
        XCTAssertEqual(b.frame.minX, 455)
    }

    func testFarFromEverythingStaysPut() {
        let f = CGRect(x: 123, y: 321, width: 50, height: 50)
        let r = Snapping.snap(f, canvas: canvas, others: [], tolerance: 6)
        XCTAssertEqual(r.frame, f)
        XCTAssertTrue(r.xGuides.isEmpty && r.yGuides.isEmpty)
    }

    func testAlignToTheCanvas() {
        let f = CGRect(x: 100, y: 100, width: 200, height: 100)
        XCTAssertEqual(Snapping.align(f, .left, canvas: canvas).minX, 0)
        XCTAssertEqual(Snapping.align(f, .right, canvas: canvas).maxX, 1000)
        XCTAssertEqual(Snapping.align(f, .centerX, canvas: canvas).midX, 500)
        XCTAssertEqual(Snapping.align(f, .bottom, canvas: canvas).maxY, 800)
        XCTAssertEqual(Snapping.align(f, .centerY, canvas: canvas).midY, 400)
        XCTAssertEqual(Snapping.align(f, .top, canvas: canvas).size, f.size)
    }

    func testSizesFollowTheDesignsShape() {
        XCTAssertEqual(StoreSizes.targets(for: CGSize(width: 1290, height: 2796)), StoreSizes.iPhonePortrait)
        XCTAssertEqual(StoreSizes.targets(for: CGSize(width: 2048, height: 2732)), StoreSizes.iPadPortrait)
        XCTAssertEqual(StoreSizes.targets(for: CGSize(width: 2880, height: 1800)), StoreSizes.mac)
        XCTAssertEqual(StoreSizes.targets(for: CGSize(width: 2796, height: 1290)).first?.width, 2868)
        XCTAssertEqual(StoreSizes.targets(for: CGSize(width: 2732, height: 2048)).first?.name, "iPad 13")
        XCTAssertEqual(StoreSizes.targets(for: .zero), [])
    }

    func testCloseShapesFillOthersFit() {
        // 6.7" design into 6.9": almost the same shape, it fills.
        let fill = StoreSizes.placement(source: CGSize(width: 1290, height: 2796), target: CGSize(width: 1320, height: 2868))
        XCTAssertGreaterThanOrEqual(fill.width, 1320 - 0.5)
        XCTAssertGreaterThanOrEqual(fill.height, 2868 - 0.5)
        // Into 5.5" (much wider): it fits whole, centered.
        let fit = StoreSizes.placement(source: CGSize(width: 1290, height: 2796), target: CGSize(width: 1242, height: 2208))
        XCTAssertEqual(fit.height, 2208, accuracy: 0.5)
        XCTAssertLessThan(fit.width, 1242)
        XCTAssertEqual(fit.midX, 621, accuracy: 0.5)
    }

    @MainActor
    func testRendersTheExactSizeWithoutTransparency() throws {
        let design = Canvas(width: 1290, height: 2796, background: .solid(RGBA(0.2, 0.4, 0.8)))
        let data = try XCTUnwrap(StoreSizes.render(design, to: StoreSizes.iPhonePortrait[3]))
        let rep = try XCTUnwrap(NSBitmapImageRep(data: data))
        XCTAssertEqual(rep.pixelsWide, 1242)
        XCTAssertEqual(rep.pixelsHigh, 2208)
        XCTAssertFalse(rep.hasAlpha)
    }
}
