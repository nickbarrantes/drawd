/// Every service, made once when the app starts.
final class AppServices {
    let preferences: any PreferenceStore
    let books: any BookStoring
    let renderer: any PageRendering
    let exporter: any BookExporting
    let background: any BackgroundTime
    let makeTicker: () -> any PlaybackTicking

    init(preferences: any PreferenceStore = DefaultsPreferenceStore(),
         books: any BookStoring = BookStore(),
         renderer: any PageRendering = PageRenderer(),
         background: any BackgroundTime = SystemBackgroundTime(),
         makeTicker: @escaping () -> any PlaybackTicking = { DisplayLinkTicker() }) {
        self.preferences = preferences
        self.books = books
        self.renderer = renderer
        exporter = BookExporter(renderer: renderer)
        self.background = background
        self.makeTicker = makeTicker
    }
}
