/// Every service, made once when the app starts.
final class AppServices {
    let preferences: any PreferenceStore

    init(preferences: any PreferenceStore = DefaultsPreferenceStore()) {
        self.preferences = preferences
    }
}
