/// The changes that can be undone. Each step is the whole book before and after. Swift shares
/// what did not change between them.
nonisolated struct UndoHistory: Sendable {
    static let limit = 100

    struct Moment: Sendable {
        var book: Book
        var place: BookPlace
    }

    private var undoSteps: [(before: Moment, after: Moment)] = []
    private var redoSteps: [(before: Moment, after: Moment)] = []

    var canUndo: Bool { !undoSteps.isEmpty }
    var canRedo: Bool { !redoSteps.isEmpty }

    /// - Parameter joining: adds the change to the last step, for a run of changes that a person
    ///   sees as one.
    mutating func record(before: Moment, after: Moment, joining: Bool = false) {
        if joining, redoSteps.isEmpty, let last = undoSteps.indices.last {
            undoSteps[last].after = after
            return
        }
        undoSteps.append((before, after))
        redoSteps = []
        if undoSteps.count > Self.limit { undoSteps.removeFirst() }
    }

    mutating func undo() -> Moment? {
        guard let step = undoSteps.popLast() else { return nil }
        redoSteps.append(step)
        return step.before
    }

    mutating func redo() -> Moment? {
        guard let step = redoSteps.popLast() else { return nil }
        undoSteps.append(step)
        return step.after
    }
}
