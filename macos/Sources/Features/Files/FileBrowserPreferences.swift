import Foundation

enum FileBrowserPreferences {
    static let defaults: UserDefaults = .ghostty
    static let defaultVisibleKey = "fileBrowser.defaultVisible"
    static let showsHiddenKey = "fileBrowser.showsHidden"
    static let widthKey = "fileBrowser.width"

    static func initiallyVisible(in defaults: UserDefaults = .ghostty) -> Bool {
        defaults.bool(forKey: defaultVisibleKey)
    }

    static func saveVisibility(_ visible: Bool, in defaults: UserDefaults = .ghostty) {
        defaults.set(visible, forKey: defaultVisibleKey)
    }

    static func savedWidth(in defaults: UserDefaults = .ghostty) -> Double {
        TerminalSidebar.files.normalizedWidth(defaults.double(forKey: widthKey))
    }

    static func saveWidth(_ width: Double, in defaults: UserDefaults = .ghostty) {
        defaults.set(TerminalSidebar.files.normalizedWidth(width), forKey: widthKey)
    }
}
