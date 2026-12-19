import SwiftUI

/// Every book, newest edit first.
struct ShelfView: View {
    @Bindable var model: ShelfViewModel
    @State private var renamed: BookSummary?
    @State private var deleted: BookSummary?
    @State private var title = ""

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 20, alignment: .top)], spacing: 24) {
                    ForEach(model.books) { book in
                        Button { Task { await model.open(book) } } label: { BookCover(model: model, book: book) }
                            .buttonStyle(.plain)
                            .accessibilityIdentifier("book")
                            .contextMenu { actions(for: book) }
                    }
                }
                .padding(20)
            }
            .overlay {
                if model.books.isEmpty {
                    ContentUnavailableView("No Books", systemImage: "book.closed", description: Text("Tap + to draw one."))
                }
            }
            .navigationTitle("Books")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Menu {
                        Button("Wide", systemImage: "rectangle") { model.addBook(shape: .wide) }
                        Button("Square", systemImage: "square") { model.addBook(shape: .square) }
                        Button("Tall", systemImage: "rectangle.portrait") { model.addBook(shape: .tall) }
                    } label: {
                        Label("New Book", systemImage: "plus")
                    } primaryAction: {
                        model.addBook()
                    }
                    .accessibilityIdentifier("new-book")
                }
            }
        }
        .alert("Rename Book", isPresented: isShown($renamed), presenting: renamed) { book in
            TextField("Name", text: $title)
            Button("Rename") { Task { await model.rename(book.id, to: title) } }
            Button("Cancel", role: .cancel) {}
        }
        .alert("Delete This Book?", isPresented: isShown($deleted), presenting: deleted) { book in
            Button("Delete", role: .destructive) { Task { await model.delete(book.id) } }
            Button("Cancel", role: .cancel) {}
        } message: { _ in
            Text("You cannot undo this.")
        }
        .alert(item: $model.problem) { problem in
            switch problem {
            case .needsUpdate: Alert(title: Text("Update drawd"), message: Text("A newer version of drawd made this book."))
            case .damaged: Alert(title: Text("This Book Does Not Open"), message: Text("Its file is damaged. drawd did not change it."))
            case .notDone: Alert(title: Text("That Did Not Work"), message: Text("Check that your device has free storage."))
            }
        }
    }

    @ViewBuilder private func actions(for book: BookSummary) -> some View {
        if book.state == .ready {
            Button("Rename", systemImage: "pencil") {
                title = book.title
                renamed = book
            }
            Button("Duplicate", systemImage: "plus.square.on.square") { Task { await model.duplicate(book.id) } }
        }
        Button("Delete", systemImage: "trash", role: .destructive) { deleted = book }
    }

    private func isShown(_ book: Binding<BookSummary?>) -> Binding<Bool> {
        Binding(get: { book.wrappedValue != nil }, set: { if !$0 { book.wrappedValue = nil } })
    }
}

private struct BookCover: View {
    var model: ShelfViewModel
    var book: BookSummary
    @State private var picture: CGImage?
    @Environment(\.displayScale) private var scale

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ZStack {
                Color.white
                if let picture {
                    Image(decorative: picture, scale: scale).resizable()
                } else if book.state != .ready {
                    Image(systemName: "exclamationmark.triangle").font(.largeTitle).foregroundStyle(.gray)
                }
            }
            .aspectRatio(book.shape.size.width / book.shape.size.height, contentMode: .fit)
            .clipShape(.rect(cornerRadius: 8))
            .shadow(color: .black.opacity(0.2), radius: 4, y: 2)

            Text(title).font(.subheadline).lineLimit(2)
        }
        .contentShape(.rect)
        .task(id: book) {
            guard book.state == .ready else { return }
            picture = await model.cover(of: book, size: ExportTiming.pixelSize(of: book.shape.size, longestSide: 260 * scale))
        }
    }

    private var title: String {
        switch book.state {
        case .ready: book.title
        case .needsUpdate: String(localized: "Needs an update")
        case .damaged: String(localized: "Damaged book")
        }
    }
}
