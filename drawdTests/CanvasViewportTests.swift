import CoreGraphics
import Testing
@testable import drawd

nonisolated struct CanvasViewportTests {
    static let views = [CGSize(width: 382, height: 548), CGSize(width: 855, height: 648),
                        CGSize(width: 500, height: 500)]

    @Test(arguments: PageShape.allCases, views)
    func aFittedPageIsWholeAndCentered(shape: PageShape, view: CGSize) {
        let placement = CanvasViewport.fitting(shape.size).placement(page: shape.size, in: view)
        #expect(placement.contentSize.width <= view.width)
        #expect(placement.contentSize.height <= view.height)
        #expect(abs(-placement.offset.x - (view.width - placement.contentSize.width) / 2) < 0.001)
        #expect(abs(-placement.offset.y - (view.height - placement.contentSize.height) / 2) < 0.001)
    }

    @Test func theSamePagePointStaysInTheMiddleWhenTheSizeChanges() {
        let page = PageShape.wide.size
        let viewport = CanvasViewport(zoom: 4, center: CGPoint(x: 512, y: 384))
        for view in Self.views {
            let placement = viewport.placement(page: page, in: view)
            let read = CanvasViewport.read(scale: placement.scale, offset: placement.offset, page: page, in: view)
            #expect(abs(read.center.x - 512) < 0.001)
            #expect(abs(read.center.y - 384) < 0.001)
            #expect(abs(read.zoom - 4) < 0.001)
        }
    }

    @Test func theViewNeverLeavesThePage() {
        let page = PageShape.wide.size
        let view = CGSize(width: 382, height: 548)
        let placement = CanvasViewport(zoom: 8, center: CGPoint(x: -500, y: 5_000)).placement(page: page, in: view)
        #expect(placement.offset.x == 0)
        #expect(abs(placement.offset.y - (placement.contentSize.height - view.height)) < 0.001)
    }

    @Test func zoomStaysInItsRange() {
        let page = PageShape.square.size
        let view = CGSize(width: 500, height: 500)
        let fit = CanvasViewport.fitScale(page: page, in: view)
        let far = CanvasViewport(zoom: 0.1, center: .zero).placement(page: page, in: view)
        let near = CanvasViewport(zoom: 99, center: .zero).placement(page: page, in: view)
        #expect(far.scale == fit)
        #expect(near.scale == fit * 8)
    }

    @Test func aViewWithNoSizeGivesFiniteNumbers() {
        let placement = CanvasViewport.fitting(PageShape.wide.size).placement(page: PageShape.wide.size, in: .zero)
        #expect(placement.scale > 0 && placement.scale.isFinite)
        #expect(placement.offset.x.isFinite && placement.offset.y.isFinite)
    }
}
