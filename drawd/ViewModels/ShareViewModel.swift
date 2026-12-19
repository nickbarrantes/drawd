import Foundation
import Observation

/// Writes a book to a file, and hands the file to the share sheet.
@Observable
final class ShareViewModel {
    enum State: Equatable {
        case idle
        case writing(Double)
        case ready(URL)
        case failed
    }

    private(set) var state = State.idle
    @ObservationIgnored private let exporter: any BookExporting
    @ObservationIgnored private var task: Task<Void, Never>?

    init(exporter: any BookExporting) {
        self.exporter = exporter
    }

    var isOpen: Bool { state != .idle }

    func share(_ book: Book, as format: ExportFormat) {
        guard !isOpen else { return }
        state = .writing(0)
        task = Task {
            do {
                let file = try await exporter.export(book, as: format) { await self.progressed($0) }
                if Task.isCancelled { await exporter.discard(file) } else { state = .ready(file) }
            } catch {
                if !Task.isCancelled { state = .failed }
            }
        }
    }

    /// Cancels the work, or deletes the file once the share sheet is done with it.
    func close() {
        task?.cancel()
        task = nil
        if case .ready(let file) = state { Task { await exporter.discard(file) } }
        state = .idle
    }

    private func progressed(_ part: Double) {
        if case .writing = state { state = .writing(part) }
    }
}
