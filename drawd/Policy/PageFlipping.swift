/// What Next and a swipe back do.
nonisolated enum PageFlipping {
    enum Flip: Equatable, Sendable {
        case go(Page.ID)
        case addPage
        case stay
    }

    /// On the last page, Next adds a page, but not after an empty one.
    static func next(in book: Book, from id: Page.ID) -> Flip {
        guard let index = book.pageIndex(id) else { return .stay }
        if index + 1 < book.pages.count { return .go(book.pages[index + 1].id) }
        return !book.isEmpty(book.pages[index]) && BookEditing.canAddPage(to: book) ? .addPage : .stay
    }

    static func previous(in book: Book, from id: Page.ID) -> Flip {
        guard let index = book.pageIndex(id), index > 0 else { return .stay }
        return .go(book.pages[index - 1].id)
    }

    /// Next is dimmed only when the book is full. It is not dimmed on an empty last page: a tap
    /// right after a stroke would be lost, because the stroke arrives late.
    static func isNextEnabled(in book: Book, from id: Page.ID) -> Bool {
        BookEditing.canAddPage(to: book) || book.pages.last?.id != id
    }
}
