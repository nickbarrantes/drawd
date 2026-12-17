import Testing
@testable import drawd

nonisolated struct CanvasSettlingTests {
    @Test func aNewCanvasIsSettled() {
        #expect(CanvasSettling().isSettled(at: 0))
    }

    @Test func aToolThatIsDownIsNeverSettled() {
        var settling = CanvasSettling()
        settling.toolBegan()
        #expect(!settling.isSettled(at: 0))
        #expect(!settling.isSettled(at: 1_000))
        #expect(settling.deadline == nil)
    }

    @Test func aReportAfterTheToolLiftsSettlesIt() {
        var settling = CanvasSettling()
        settling.toolBegan()
        settling.toolEnded(at: 10)
        #expect(!settling.isSettled(at: 10))
        settling.drawingChanged()
        #expect(settling.isSettled(at: 10))
    }

    @Test func aStrokeThatIsNeverReportedSettlesAtTheDeadline() {
        var settling = CanvasSettling()
        settling.toolBegan()
        settling.toolEnded(at: 10)
        #expect(settling.deadline == 10 + CanvasSettling.timeout)
        #expect(!settling.isSettled(at: 10.2))
        #expect(settling.isSettled(at: 10 + CanvasSettling.timeout))
    }

    @Test func aReportOfAnEarlierStrokeDoesNotSettleTheStrokeInProgress() {
        var settling = CanvasSettling()
        settling.toolBegan()
        settling.toolEnded(at: 10)
        settling.toolBegan()
        settling.drawingChanged()
        #expect(!settling.isSettled(at: 100))
    }

    @Test func theEndOfOneStrokeCountsOnce() {
        var settling = CanvasSettling()
        settling.toolBegan()
        settling.toolEnded(at: 10)
        settling.toolEnded(at: 10.2)
        #expect(settling.deadline == 10 + CanvasSettling.timeout)
        settling.drawingChanged()
        settling.toolEnded(at: 11)
        #expect(settling.isSettled(at: 11))
    }
}
