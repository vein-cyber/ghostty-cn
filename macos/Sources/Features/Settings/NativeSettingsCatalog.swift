import Foundation

/// macOS configuration groups beyond the common settings shown first in each category.
enum NativeSettingsCatalog {
    static let groups: [(section: NativeSettingsSection, settings: [NativeSetting])] = [
        group(.terminal, String(localized: "Startup Commands"), [
            .init("command", String(localized: "Shell Command"), format: .text),
            .init("initial-command", String(localized: "First Terminal Command"), format: .text),
            .init("working-directory", String(localized: "Initial Working Directory"), format: .directory),
        ], repeated: [
            .init(id: "env", title: String(localized: "Environment Variables"), example: "NAME=value"),
            .init(id: "input", title: String(localized: "Startup Input"), example: "raw:hello"),
        ]),
        group(.application, String(localized: "Configuration Files"), [
            .init("config-default-files", String(localized: "Load Default Configuration Files"), format: .toggle),
        ], note: String(localized: "Use a leading ? for an optional file. Relative paths resolve from the configuration file."), repeated: [
            .init(id: "config-file", title: String(localized: "Additional Configuration Files"), example: "?~/.config/panejet/local.ghostty"),
        ]),
        group(.terminal, String(localized: "Notifications and Bell"), [
            .init("bell-features", String(localized: "Bell Feedback"), format: .text),
            .init("bell-audio-path", String(localized: "Bell Sound File"), format: .file,
                  help: String(localized: "Add audio to Bell Feedback to play this sound.")),
            .init("bell-audio-volume", String(localized: "Bell Sound Volume"), format: .double),
            .init("notify-on-command-finish-action", String(localized: "Command Completion Actions"), format: .text),
            .init("notify-on-command-finish-after", String(localized: "Minimum Command Duration"), format: .text, help: String(localized: "Enter a duration such as 5s or 500ms.")),
            .init("abnormal-command-exit-runtime", String(localized: "Abnormal Exit Time Threshold"), format: .unsigned, help: String(localized: "In milliseconds.")),
        ]),
        group(.terminal, String(localized: "Links"), [
            .init("link-url", String(localized: "Detect URLs"), format: .toggle),
            .init("link-osc8", String(localized: "Allow OSC 8 Hyperlinks"), format: .toggle),
            .init("link-previews", String(localized: "Link Previews"), choices: [
                .init("true", String(localized: "On")),
                .init("false", String(localized: "Off")),
                .init("osc8", String(localized: "OSC 8 Only")),
            ]),
        ]),
        group(.application, String(localized: "Updates"), [
            .init("auto-update", String(localized: "Automatic Updates"), choices: [
                .init("", String(localized: "Automatic")),
                .init("off", String(localized: "Off")),
                .init("check", String(localized: "Check Only")),
                .init("download", String(localized: "Download Automatically")),
            ]),
            .init("auto-update-channel", String(localized: "Update Channel"), choices: [
                .init("", String(localized: "Automatic")),
                .init("stable", String(localized: "Stable Release")),
                .init("tip", String(localized: "Development Builds")),
            ]),
        ]),
        group(.window, String(localized: "Quick Terminal Size and Spaces"), [
            .init("quick-terminal-size", String(localized: "Quick Terminal Size"), format: .text),
            .init("quick-terminal-space-behavior", String(localized: "Quick Terminal Space Behavior"), choices: [
                .init("move", String(localized: "Move to Current Space")),
                .init("remain", String(localized: "Stay in Original Space")),
            ]),
        ], note: String(localized: "Specify a percentage or pixels, such as 25% or 400px. Use a comma to set both dimensions.")),
        group(.terminal, String(localized: "Scrollback"), [
            .init("scrollback-compression", String(localized: "Compress Scrollback"), format: .toggle),
            .init("scrollback-limit-bytes", String(localized: "Scrollback Limit in Bytes"), format: .text),
            .init("scrollback-limit-lines", String(localized: "Scrollback Limit in Lines"), format: .text),
            .init("scroll-to-bottom", String(localized: "Scroll to Bottom Automatically"), format: .text),
        ], note: String(localized: "Enter a whole number or unlimited. The first limit reached takes effect.")),
        group(.terminal, String(localized: "Shell and Terminal Compatibility"), [
            .init("shell-integration-features", String(localized: "Shell Integration Features"), format: .text),
            .init("term", String(localized: "TERM Environment Variable"), format: .text),
            .init("enquiry-response", String(localized: "Terminal Enquiry Response"), format: .text),
            .init("osc-color-report-format", String(localized: "OSC Color Report Format"), choices: [
                .init("8-bit", String(localized: "8-bit")),
                .init("16-bit", String(localized: "16-bit")),
                .init("none", String(localized: "Off")),
            ]),
            .init("vt-kam-allowed", String(localized: "Allow Terminal Apps to Lock the Keyboard"), format: .toggle),
            .init("vt-xt-checksum-report", String(localized: "Allow Terminal Checksum Reports"), format: .toggle),
            .init("vt-xt-checksum-extension", String(localized: "Terminal Checksum Options"), format: .text),
            .init("image-storage-limit", String(localized: "Inline Image Storage Limit"), format: .unsigned, help: String(localized: "In bytes. Use 0 to disable inline images.")),
        ]),
        group(.terminal, String(localized: "Clipboard Limits and Substitutions"), [
            .init("clipboard-write-limit-bytes", String(localized: "Clipboard Write Limit in Bytes"), format: .text, help: String(localized: "Enter a byte count or unlimited.")),
        ], repeated: [
            .init(id: "clipboard-codepoint-map", title: String(localized: "Replace Characters When Copying"), example: "U+2500=-"),
        ]),
        group(.window, String(localized: "Window Placement and Full Screen"), [
            .init("fullscreen", String(localized: "Open New Windows in Full Screen"), choices: [
                .init("false", String(localized: "Off")),
                .init("true", String(localized: "Native Full Screen")),
                .init("non-native", String(localized: "Non-native Full Screen")),
                .init("non-native-visible-menu", String(localized: "Keep Menu Bar Visible")),
                .init("non-native-padded-notch", String(localized: "Allow Space for the Notch")),
            ]),
            .init("macos-non-native-fullscreen", String(localized: "Full Screen Behavior"), choices: [
                .init("false", String(localized: "Native Full Screen")),
                .init("true", String(localized: "Non-native Full Screen")),
                .init("visible-menu", String(localized: "Keep Menu Bar Visible")),
                .init("padded-notch", String(localized: "Allow Space for the Notch")),
            ]),
            .init("window-position-x", String(localized: "Initial Window X Position"), format: .text, help: String(localized: "Enter a signed screen coordinate in points.")),
            .init("window-position-y", String(localized: "Initial Window Y Position"), format: .text, help: String(localized: "Enter a signed screen coordinate in points.")),
            .init("confirm-close-surface", String(localized: "Confirm Before Closing a Terminal"), choices: [
                .init("false", String(localized: "Never")),
                .init("true", String(localized: "While Commands Are Running")),
                .init("always", String(localized: "Always")),
            ]),
            .init("undo-timeout", String(localized: "Window Close Undo Timeout"), format: .text, help: String(localized: "Enter a duration such as 5s.")),
        ]),
        group(.window, String(localized: "Split and Resize Appearance"), [
            .init("window-padding-color", String(localized: "Padding Color Source"), choices: [
                .init("background", String(localized: "Background Color")),
                .init("extend", String(localized: "Extend Edge Colors")),
                .init("extend-always", String(localized: "Always Extend Edge Colors")),
            ]),
            .init("drag-handle", String(localized: "Split Drag Handle"), choices: [
                .init("auto", String(localized: "Automatic")),
                .init("always", String(localized: "Always")),
                .init("never", String(localized: "Never")),
            ]),
            .init("resize-overlay-position", String(localized: "Resize Overlay Position"), choices: [
                .init("center", String(localized: "Center")),
                .init("top-left", String(localized: "Top Left")),
                .init("top-center", String(localized: "Top Center")),
                .init("top-right", String(localized: "Top Right")),
                .init("bottom-left", String(localized: "Bottom Left")),
                .init("bottom-center", String(localized: "Bottom Center")),
                .init("bottom-right", String(localized: "Bottom Right")),
            ]),
            .init("resize-overlay-duration", String(localized: "Resize Overlay Duration"), format: .text, help: String(localized: "Enter a duration such as 750ms.")),
            .init("split-preserve-zoom", String(localized: "Preserve Split Zoom"), format: .text),
        ]),
        group(.appearance, String(localized: "Background Image and Effects"), [
            .init("background-blur", String(localized: "Background Blur"), format: .mixed, help: String(localized: "Choose a preset or enter a blur radius from 0 to 255. Glass requires macOS 26 or later."), choices: [
                .init("false", String(localized: "Off")),
                .init("true", String(localized: "On")),
                .init("macos-glass-regular", String(localized: "Regular Glass")),
                .init("macos-glass-clear", String(localized: "Clear Glass")),
            ]),
            .init("background-image", String(localized: "Background Image"), format: .file),
            .init("background-image-opacity", String(localized: "Background Image Opacity"), format: .float, help: String(localized: "Relative to the terminal background opacity. Values above 1 are supported.")),
            .init("background-image-position", String(localized: "Background Image Position"), choices: [
                .init("center", String(localized: "Center")),
                .init("top-left", String(localized: "Top Left")),
                .init("top-center", String(localized: "Top Center")),
                .init("top-right", String(localized: "Top Right")),
                .init("center-left", String(localized: "Center Left")),
                .init("center-center", String(localized: "Center")),
                .init("center-right", String(localized: "Center Right")),
                .init("bottom-left", String(localized: "Bottom Left")),
                .init("bottom-center", String(localized: "Bottom Center")),
                .init("bottom-right", String(localized: "Bottom Right")),
            ]),
            .init("background-image-fit", String(localized: "Background Image Fit"), choices: [
                .init("contain", String(localized: "Contain Image")),
                .init("cover", String(localized: "Fill the Window")),
                .init("stretch", String(localized: "Stretch Image")),
                .init("none", String(localized: "Original Size")),
            ]),
            .init("background-image-repeat", String(localized: "Tile Background Image"), format: .toggle),
        ]),
        group(.appearance, String(localized: "Rendering and Split Colors"), [
            .init("window-colorspace", String(localized: "Window Color Space"), choices: [
                .init("srgb", String(localized: "sRGB")),
                .init("display-p3", String(localized: "Display P3")),
            ]),
            .init("window-vsync", String(localized: "Vertical Sync"), format: .toggle),
            .init("alpha-blending", String(localized: "Alpha Blending"), choices: [
                .init("native", String(localized: "Native Color Space")),
                .init("linear", String(localized: "Linear")),
                .init("linear-corrected", String(localized: "Linear with Text Correction")),
            ]),
            .init("bold-color", String(localized: "Bold Text Color"), format: .terminalColor),
            .init("split-divider-color", String(localized: "Split Divider Color"), format: .color),
            .init("unfocused-split-fill", String(localized: "Unfocused Split Tint"), format: .color),
        ]),
        group(.appearance, String(localized: "Search Highlight Colors"), [
            .init("search-foreground", String(localized: "Search Match Text Color"), format: .terminalColor),
            .init("search-background", String(localized: "Search Match Background Color"), format: .terminalColor),
            .init("search-selected-foreground", String(localized: "Current Match Text Color"), format: .terminalColor),
            .init("search-selected-background", String(localized: "Current Match Background Color"), format: .terminalColor),
        ]),
        group(.appearance, String(localized: "Font Shaping and Character Mapping"), [
            .init("font-synthetic-style", String(localized: "Synthetic Font Styles"), format: .text),
            .init("font-shaping-break", String(localized: "Font Shaping Breaks"), format: .text),
            .init("grapheme-width-method", String(localized: "Character Width Calculation"), choices: [
                .init("unicode", String(localized: "Unicode")),
                .init("legacy", String(localized: "Legacy")),
            ]),
        ], repeated: [
            .init(id: "font-codepoint-map", title: String(localized: "Fonts for Unicode Ranges"), example: "U+E000-U+F8FF=Symbols Nerd Font Mono"),
        ]),
        group(.appearance, String(localized: "Font Metrics"), [
            .init("adjust-cell-width", String(localized: "Cell Width Adjustment"), format: .text),
            .init("adjust-cell-height", String(localized: "Cell Height Adjustment"), format: .text),
            .init("adjust-font-baseline", String(localized: "Font Baseline Adjustment"), format: .text),
            .init("adjust-underline-position", String(localized: "Underline Position Adjustment"), format: .text),
            .init("adjust-underline-thickness", String(localized: "Underline Thickness Adjustment"), format: .text),
            .init("adjust-strikethrough-position", String(localized: "Strikethrough Position Adjustment"), format: .text),
            .init("adjust-strikethrough-thickness", String(localized: "Strikethrough Thickness Adjustment"), format: .text),
            .init("adjust-overline-position", String(localized: "Overline Position Adjustment"), format: .text),
            .init("adjust-overline-thickness", String(localized: "Overline Thickness Adjustment"), format: .text),
            .init("adjust-cursor-thickness", String(localized: "Cursor Thickness Adjustment"), format: .text),
            .init("adjust-cursor-height", String(localized: "Cursor Height Adjustment"), format: .text),
            .init("adjust-box-thickness", String(localized: "Box Drawing Thickness Adjustment"), format: .text),
            .init("adjust-icon-height", String(localized: "Icon Height Adjustment"), format: .text),
        ], note: String(localized: "Enter a signed pixel adjustment or percentage, such as -1 or 10%.")),
        group(.shortcuts, String(localized: "Modifier Keys"), [
            .init("macos-option-as-alt", String(localized: "Use Option as Alt"), choices: [
                .init("", String(localized: "Automatic")),
                .init("false", String(localized: "Neither Key")),
                .init("true", String(localized: "Both Keys")),
                .init("left", String(localized: "Left Option")),
                .init("right", String(localized: "Right Option")),
            ]),
        ], repeated: [
            .init(id: "key-remap", title: String(localized: "Modifier Key Remapping"), example: "left_alt=left_super"),
        ]),
        group(.shortcuts, String(localized: "Command Palette"), [], note: String(localized: "Add custom entries using Ghostty’s title and action syntax."), repeated: [
            .init(id: "command-palette-entry", title: String(localized: "Custom Command Palette Entries"), example: "title:\"New tab\",action:\"new_tab\""),
        ]),
        group(.terminal, String(localized: "Scrolling and Selection"), [
            .init("mouse-scroll-multiplier", String(localized: "Mouse and Trackpad Scroll Speed"), format: .text),
            .init("click-repeat-interval", String(localized: "Double-Click Interval"), format: .unsigned, help: String(localized: "In milliseconds. Use 0 for the system interval.")),
            .init("selection-word-chars", String(localized: "Word Selection Delimiters"), format: .literal),
        ]),
        group(.application, String(localized: "Dock"), [
            .init("macos-hidden", String(localized: "Hide from the Dock and App Switcher"), choices: [
                .init("never", String(localized: "Never")),
                .init("always", String(localized: "Always")),
            ]),
            .init("macos-dock-drop-behavior", String(localized: "Drop on Dock Icon"), choices: [
                .init("new-tab", String(localized: "New Tab")),
                .init("new-window", String(localized: "New Window")),
            ]),
        ]),
        group(.appearance, String(localized: "App Icon"), [
            .init("macos-icon", String(localized: "Icon Style"), choices: [
                .init("official", String(localized: "Official Icon")),
                .init("blueprint", String(localized: "Blueprint")),
                .init("chalkboard", String(localized: "Chalkboard")),
                .init("microchip", String(localized: "Microchip")),
                .init("glass", String(localized: "Glass")),
                .init("holographic", String(localized: "Holographic")),
                .init("paper", String(localized: "Paper")),
                .init("retro", String(localized: "Retro")),
                .init("xray", String(localized: "X-Ray")),
                .init("custom", String(localized: "Custom File")),
                .init("custom-style", String(localized: "Colorable Icon")),
            ]),
            .init("macos-custom-icon", String(localized: "Icon File"), format: .file),
            .init("macos-icon-frame", String(localized: "Icon Frame"), choices: [
                .init("aluminum", String(localized: "Aluminum")),
                .init("beige", String(localized: "Beige")),
                .init("plastic", String(localized: "Plastic")),
                .init("chrome", String(localized: "Chrome")),
            ]),
            .init("macos-icon-ghost-color", String(localized: "Icon Mark Color"), format: .color),
            .init("macos-icon-screen-color", String(localized: "Screen Colors"), format: .text),
        ]),
        group(.application, String(localized: "Security and Automation"), [
            .init("macos-applescript", String(localized: "Enable AppleScript"), format: .toggle),
            .init("macos-shortcuts", String(localized: "Allow macOS Shortcuts"), choices: [
                .init("ask", String(localized: "Ask")),
                .init("allow", String(localized: "Allow")),
                .init("deny", String(localized: "Deny")),
            ]),
        ]),
        group(.appearance, String(localized: "Custom Shaders"), [
            .init("custom-shader-animation", String(localized: "Animate Custom Shaders"), choices: [
                .init("false", String(localized: "Off")),
                .init("true", String(localized: "When Visible")),
                .init("always", String(localized: "Always")),
            ]),
        ], repeated: [
            .init(id: "custom-shader", title: String(localized: "Custom Shader Files"), example: "~/.config/panejet/effect.glsl"),
        ]),
    ]

    private static func group(
        _ category: NativeSettingsSection.Category, _ title: String, _ settings: [NativeSetting],
        note: String? = nil, repeated: [NativeSettingsSection.Repeated] = []
    ) -> (section: NativeSettingsSection, settings: [NativeSetting]) {
        let section = NativeSettingsSection(category, title, settings.map(\.id).joined(separator: " "),
                                            note: note, repeated: repeated)
        return (section, settings)
    }
}
