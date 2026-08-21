import CoreGraphics

struct ModifierKeyFlags: OptionSet, Codable, Equatable {
    let rawValue: UInt64

    static let command = ModifierKeyFlags(rawValue: CGEventFlags.maskCommand.rawValue)
    static let option = ModifierKeyFlags(rawValue: CGEventFlags.maskAlternate.rawValue)
    static let control = ModifierKeyFlags(rawValue: CGEventFlags.maskControl.rawValue)
    static let shift = ModifierKeyFlags(rawValue: CGEventFlags.maskShift.rawValue)

    /// The modifiers the Preferences UI offers as exit keys. Kept separate from
    /// `defaultFlags` on purpose: this one is the set of *valid* bits, used to sanitize
    /// persisted values, while `defaultFlags` is only the initial choice. They happen to
    /// match today — merging them would mean a narrower default silently strips a wider
    /// selection on load, and a fifth selectable modifier strips itself.
    static let selectableFlags: ModifierKeyFlags = [.command, .option, .control, .shift]

    static let defaultFlags: ModifierKeyFlags = [.command, .option, .control, .shift]

    var count: Int {
        rawValue.nonzeroBitCount
    }
}
