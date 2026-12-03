import Foundation

enum FileBrowserPreferences {
    static let defaults: UserDefaults = .ghostty
    static let defaultVisibleKey = "fileBrowser.defaultVisible"
    static let showsHiddenKey = "fileBrowser.showsHidden"
    static let widthKey = "fileBrowser.width"
    static let defaultWidth = 300.0
    static let minimumWidth = 240.0
    static let maximumWidth = 600.0
    static let minimumTerminalWidth = 160.0

    static func initiallyVisible(in defaults: UserDefaults = .ghostty) -> Bool {
        defaults.bool(forKey: defaultVisibleKey)
    }

    static func saveVisibility(_ visible: Bool, in defaults: UserDefaults = .ghostty) {
        defaults.set(visible, forKey: defaultVisibleKey)
    }

    static func normalizedWidth(_ value: Double) -> Double {
        guard value.isFinite, value > 0 else { return defaultWidth }
        return min(max(value, minimumWidth), maximumWidth)
    }

    /// Narrow windows adapt without replacing the user's preferred width.
    static func effectiveWidth(_ preferred: Double, available: Double) -> Double {
        guard available.isFinite, available > 0 else { return 0 }
        let limit = max(0, min(maximumWidth, available - minimumTerminalWidth - 1))
        return min(normalizedWidth(preferred), limit)
    }

    static func savedWidth(in defaults: UserDefaults = .ghostty) -> Double {
        normalizedWidth(defaults.double(forKey: widthKey))
    }

    static func saveWidth(_ width: Double, in defaults: UserDefaults = .ghostty) {
        defaults.set(normalizedWidth(width), forKey: widthKey)
    }
}
