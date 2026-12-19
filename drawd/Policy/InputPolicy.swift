import Foundation

/// Who draws: fingers and Pencil, or the Pencil only. A finger that does not draw can flip.
nonisolated enum InputPolicy {
    /// How long a palm can rest after the Pencil lifts. A guess, to check on a real device.
    static let palmTime: TimeInterval = 0.5

    /// - Parameters:
    ///   - userChoice: the "Draw with finger" switch, or nil if the user never touched it.
    ///   - pencilSeen: the app has seen a Pencil on this device.
    ///   - systemPencilOnly: the system setting "Only Draw with Apple Pencil".
    static func fingersDraw(userChoice: Bool?, pencilSeen: Bool, systemPencilOnly: Bool) -> Bool {
        userChoice ?? (!pencilSeen && !systemPencilOnly)
    }

    /// - Parameter sincePencil: the time since the Pencil was last on the page. 0 while it is
    ///   there, and nil if it never was.
    static func swipeFlips(fingersDraw: Bool, sincePencil: TimeInterval?) -> Bool {
        !fingersDraw && (sincePencil ?? .infinity) > palmTime
    }
}
