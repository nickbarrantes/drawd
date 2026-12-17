import CoreGraphics
import Testing
@testable import drawd

nonisolated struct EditorLayoutTests {
    static let strip = EditorLayout.stripThickness

    /// Content areas to check: size, and the fold in the same coordinates.
    struct Case: CustomTestStringConvertible {
        var testDescription: String
        var size: CGSize
        var fold: CGRect?
    }

    static let cases: [Case] = [
        Case(testDescription: "Duo outer, tall", size: CGSize(width: 382, height: 644)),
        Case(testDescription: "Duo outer, wide", size: CGSize(width: 594, height: 445)),
        Case(testDescription: "Duo inner, tall", size: CGSize(width: 669, height: 835)),
        Case(testDescription: "Duo inner, wide", size: CGSize(width: 867, height: 648)),
        Case(testDescription: "Duo laptop", size: CGSize(width: 669, height: 835),
             fold: CGRect(x: 0, y: 370, width: 669, height: 32)),
        Case(testDescription: "Duo book", size: CGSize(width: 867, height: 648),
             fold: CGRect(x: 460, y: 0, width: 32, height: 648)),
        Case(testDescription: "Duo Split View, fold at the edge", size: CGSize(width: 391, height: 648),
             fold: CGRect(x: 380, y: 0, width: 32, height: 648)),
        Case(testDescription: "Duo Split View, fold at the start", size: CGSize(width: 391, height: 648),
             fold: CGRect(x: -20, y: 0, width: 32, height: 648)),
        Case(testDescription: "iPhone", size: CGSize(width: 402, height: 778)),
        Case(testDescription: "iPad", size: CGSize(width: 834, height: 1130)),
    ]

    @Test func aTallAreaPutsTheControlsInARowAtTheBottom() {
        let layout = EditorLayout.make(in: CGRect(x: 0, y: 0, width: 400, height: 700), fold: nil)
        #expect(layout.controls == CGRect(x: 0, y: 700 - Self.strip, width: 400, height: Self.strip))
        #expect(layout.page == CGRect(x: 0, y: 0, width: 400, height: 700 - Self.strip))
    }

    @Test func aWideAreaPutsTheControlsInAColumnAtTheEnd() {
        let layout = EditorLayout.make(in: CGRect(x: 0, y: 0, width: 700, height: 400), fold: nil)
        #expect(layout.controls == CGRect(x: 700 - Self.strip, y: 0, width: Self.strip, height: 400))
        #expect(layout.page == CGRect(x: 0, y: 0, width: 700 - Self.strip, height: 400))
    }

    @Test func aFoldSideToSideSplitsTheAreaAboveAndBelow() {
        let layout = EditorLayout.make(in: CGRect(x: 0, y: 0, width: 669, height: 835),
                                       fold: CGRect(x: 0, y: 400, width: 669, height: 32))
        #expect(layout.page == CGRect(x: 0, y: 0, width: 669, height: 400))
        #expect(layout.controls == CGRect(x: 0, y: 432, width: 669, height: Self.strip))
    }

    @Test func aFoldTopToBottomSplitsTheAreaBeforeAndAfter() {
        let layout = EditorLayout.make(in: CGRect(x: 0, y: 0, width: 867, height: 648),
                                       fold: CGRect(x: 420, y: 0, width: 32, height: 648))
        #expect(layout.page == CGRect(x: 0, y: 0, width: 420, height: 648))
        #expect(layout.controls == CGRect(x: 452, y: 0, width: Self.strip, height: 648))
    }

    @Test(arguments: cases)
    func bothPartsShowAndStayClearOfTheFold(_ item: Case) {
        let bounds = CGRect(origin: .zero, size: item.size)
        let layout = EditorLayout.make(in: bounds, fold: item.fold)
        for part in [layout.page, layout.controls] {
            #expect(part.width > 0 && part.height > 0)
            #expect(bounds.contains(part))
            if let fold = item.fold {
                let overlap = part.intersection(fold)
                #expect(overlap.isNull || overlap.width * overlap.height == 0)
            }
        }
        let shared = layout.page.intersection(layout.controls)
        #expect(shared.isNull || shared.width * shared.height == 0)
    }

    @Test func anEmptyAreaGivesEmptyPartsAndNoNegativeSizes() {
        let layout = EditorLayout.make(in: .zero, fold: nil)
        #expect(layout.page.width >= 0 && layout.page.height >= 0)
        #expect(layout.controls.width >= 0 && layout.controls.height >= 0)
    }
}
