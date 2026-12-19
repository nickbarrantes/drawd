import Observation

/// The selected tool, its width and color, who draws, and the onion skin.
@Observable
final class ToolsViewModel {
    private let store: any PreferenceStore
    private(set) var settings: ToolSettings
    private var fingerChoice: Bool?
    private var pencilSeen: Bool
    private var systemPencilOnly = false
    var isOnionSkinOn: Bool { didSet { save() } }

    init(store: any PreferenceStore) {
        self.store = store
        let preferences = store.preferences
        settings = preferences.tools
        fingerChoice = preferences.fingerChoice
        pencilSeen = preferences.pencilSeen
        isOnionSkinOn = preferences.onionSkin ?? true
    }

    func select(_ tool: DrawingTool) {
        settings.select(tool)
        save()
    }

    func select(_ width: InkWidth) {
        settings.width = width
        save()
    }

    func select(_ color: InkColor) {
        settings.color = color
        save()
    }

    func perform(_ action: PencilToolSwitch) {
        select(action.nextTool(after: settings))
    }

    var fingersDraw: Bool {
        get {
            InputPolicy.fingersDraw(userChoice: fingerChoice, pencilSeen: pencilSeen,
                                    systemPencilOnly: systemPencilOnly)
        }
        set {
            fingerChoice = newValue
            save()
        }
    }

    func sawPencil() {
        guard !pencilSeen else { return }
        pencilSeen = true
        save()
    }

    func systemSettingChanged(pencilOnly: Bool) {
        systemPencilOnly = pencilOnly
    }

    private func save() {
        store.preferences.tools = settings
        store.preferences.fingerChoice = fingerChoice
        store.preferences.pencilSeen = pencilSeen
        store.preferences.onionSkin = isOnionSkinOn
    }
}
