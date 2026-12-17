/// Who draws: fingers and Pencil, or the Pencil only.
nonisolated enum InputPolicy {
    /// - Parameters:
    ///   - userChoice: the "Draw with finger" switch, or nil if the user never touched it.
    ///   - pencilSeen: the app has seen a Pencil on this device.
    ///   - systemPencilOnly: the system setting "Only Draw with Apple Pencil".
    static func fingersDraw(userChoice: Bool?, pencilSeen: Bool, systemPencilOnly: Bool) -> Bool {
        userChoice ?? (!pencilSeen && !systemPencilOnly)
    }
}
