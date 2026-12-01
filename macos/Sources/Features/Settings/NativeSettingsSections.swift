import Foundation

struct NativeSettingsSection: Identifiable {
    struct Repeated: Identifiable {
        let id: String
        let title: String
        let example: String
    }

    let category: NativeSetting.Category
    let title: String
    let keys: [String]
    let repeated: [Repeated]
    let note: String?
    var id: String { "\(category.rawValue)/\(keys.first ?? repeated.first?.id ?? title)" }

    init(_ category: NativeSetting.Category, _ title: String, _ keys: String = "", note: String? = nil, repeated: [Repeated] = []) {
        self.category = category
        self.title = title
        self.keys = keys.split(separator: " ").map(String.init)
        self.repeated = repeated
        self.note = note
    }

    static let all: [Self] = [
        .init(.application, String(localized: "General"), "title desktop-notifications link-url"),
        .init(.application, String(localized: "Startup"), "initial-window maximize"),
        .init(.application, String(localized: "Shutdown"), "wait-after-command quit-after-last-window-closed"),
        .init(.application, String(localized: "Quick Terminal"),
              "quick-terminal-position quick-terminal-screen quick-terminal-autohide quick-terminal-animation-duration"),
        .init(.terminal, String(localized: "Shell Integration"), "shell-integration"),
        .init(.terminal, String(localized: "Command Notifications"), "notify-on-command-finish"),
        .init(.terminal, String(localized: "Display"), "scrollback-compression progress-style"),
        .init(.terminal, String(localized: "Protocol & Compatibility"), "title-report vt-window-resize-allowed"),
        .init(.clipboard, String(localized: "Clipboard Access"), "clipboard-read clipboard-write"),
        .init(.clipboard, String(localized: "Copy and Paste"),
              "copy-on-select clipboard-trim-trailing-spaces clipboard-paste-protection clipboard-paste-bracketed-safe"),
        .init(.window, String(localized: "General"),
              "window-title-font-family window-vsync window-inherit-working-directory tab-inherit-working-directory " +
              "split-inherit-working-directory window-inherit-font-size window-colorspace window-save-state window-new-tab-position"),
        .init(.window, String(localized: "Appearance"),
              "window-theme window-decoration window-padding-x window-padding-y window-padding-balance background-opacity " +
              "background-opacity-cells scrollbar unfocused-split-opacity"),
        .init(.window, String(localized: "Sizing & Resizing"), "window-width window-height window-step-resize resize-overlay",
              note: String(localized: "Set both the initial width and height to choose a window size in terminal cells.")),
        .init(.colors, String(localized: "Theme"), "theme faint-opacity minimum-contrast"),
        .init(.colors, String(localized: "Base Colors"),
              "background foreground selection-background selection-foreground selection-clear-on-typing selection-clear-on-copy",
              note: String(localized: "Colors set here override the corresponding colors in the selected theme.")),
        .init(.colors, String(localized: "Cursor"), "cursor-color cursor-text cursor-opacity cursor-style cursor-style-blink"),
        .init(.colors, String(localized: "Color Palette"), "palette-generate palette-harmonious", repeated: [
            .init(id: "palette", title: String(localized: "Palette Overrides"), example: "4=#80a0ff"),
        ]),
        .init(.fonts, String(localized: "General"), "font-size font-thicken font-thicken-strength", repeated: [
            .init(id: "font-feature", title: String(localized: "Font Features"), example: "-liga"),
        ]),
        .init(.fonts, String(localized: "Font Families"),
              note: String(localized: "Ghostty includes JetBrains Mono Nerd Font. Additional families are tried in the order shown."), repeated: [
            .init(id: "font-family", title: String(localized: "Regular Font Family"), example: "JetBrains Mono"),
            .init(id: "font-family-bold", title: String(localized: "Bold Font Family"), example: "JetBrains Mono"),
            .init(id: "font-family-italic", title: String(localized: "Italic Font Family"), example: "JetBrains Mono"),
            .init(id: "font-family-bold-italic", title: String(localized: "Bold Italic Font Family"), example: "JetBrains Mono"),
        ]),
        .init(.fonts, String(localized: "Font Styles"), "font-style font-style-bold font-style-italic font-style-bold-italic",
              note: String(localized: "Enter a style name such as Heavy, or enter false to disable that style.")),
        .init(.fonts, String(localized: "Font Variations"), repeated: [
            .init(id: "font-variation", title: String(localized: "Regular Font Variation"), example: "wght=500"),
            .init(id: "font-variation-bold", title: String(localized: "Bold Font Variation"), example: "wght=700"),
            .init(id: "font-variation-italic", title: String(localized: "Italic Font Variation"), example: "wght=500"),
            .init(id: "font-variation-bold-italic", title: String(localized: "Bold Italic Font Variation"), example: "wght=700"),
        ]),
        .init(.mouse, String(localized: "Pointer and Focus"),
              "cursor-click-to-move mouse-hide-while-typing focus-follows-mouse"),
        .init(.mouse, String(localized: "Mouse Buttons"),
              "mouse-reporting mouse-shift-capture right-click-action middle-click-action"),
        .init(.advanced, String(localized: "Title Bar"),
              "macos-titlebar-style macos-titlebar-proxy-icon macos-window-shadow macos-window-buttons"),
        .init(.advanced, String(localized: "Security and Automation"),
              "macos-auto-secure-input macos-secure-input-indication macos-applescript"),
    ] + NativeSettingsCatalog.groups.map(\.section)

    private static let settings = Dictionary(uniqueKeysWithValues: NativeSetting.all.map { ($0.id, $0) })

    var settings: [NativeSetting] { keys.compactMap { Self.settings[$0] } }

}
