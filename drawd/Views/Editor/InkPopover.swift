import SwiftUI

/// Width and color.
struct InkPopover: View {
    var model: EditorViewModel
    @Environment(\.self) private var environment

    private var settings: ToolSettings { model.tools.settings }

    var body: some View {
        VStack(spacing: 20) {
            Picker("Width", selection: Binding(get: { settings.width }, set: { model.tools.select($0) })) {
                Text("Thin").tag(InkWidth.thin)
                Text("Medium").tag(InkWidth.medium)
                Text("Thick").tag(InkWidth.thick)
            }
            .pickerStyle(.segmented)

            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 4), spacing: 12) {
                ForEach(Array(InkColor.palette.enumerated()), id: \.offset) { index, color in
                    Button { model.pick(color) } label: {
                        Circle()
                            .fill(Color(color.uiColor))
                            .frame(width: 36, height: 36)
                            .padding(4)
                            .overlay { Circle().strokeBorder(.tint, lineWidth: settings.color == color ? 3 : 0) }
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(Self.names[index])
                    .accessibilityAddTraits(settings.color == color ? .isSelected : [])
                    .accessibilityIdentifier("color-\(index)")
                }
            }

            ColorPicker("More Colors", selection: Binding(
                get: { Color(settings.color.uiColor) },
                set: { model.pick(InkColor($0.resolve(in: environment))) }
            ), supportsOpacity: false)
        }
        .padding(20)
        .frame(minWidth: 260)
        // A sheet would cover the ink button on a small screen.
        .presentationCompactAdaptation(.popover)
    }

    /// In the order of `InkColor.palette`.
    private static let names: [LocalizedStringKey] =
        ["Black", "Gray", "Red", "Orange", "Yellow", "Green", "Blue", "Purple"]
}
