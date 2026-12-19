/// What Next and a swipe back do.
nonisolated enum PageFlipping {
    enum Flip: Equatable, Sendable {
        case go(Page.ID)
        case addPage
        case stay
    }

    /// On the last page, Next adds a page.
    static func next(in book: Book, from id: Page.ID) -> Flip {
        guard let index = book.pageIndex(id) else { return .stay }
        if index + 1 < book.pages.count { return .go(book.pages[index + 1].id) }
        return BookEditing.canAddPage(to: book) ? .addPage : .stay
    }

    static func previous(in book: Book, from id: Page.ID) -> Flip {
        guard let index = book.pageIndex(id), index > 0 else { return .stay }
        return .go(book.pages[index - 1].id)
    }
}
