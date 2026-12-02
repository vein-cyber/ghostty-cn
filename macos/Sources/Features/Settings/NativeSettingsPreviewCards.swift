import AppKit
import GhosttyKit
import SwiftUI
import UniformTypeIdentifiers

struct NativeSettingsPreviewCard<Artwork: View>: View {
    let title: String
    let isSelected: Bool
    let appearance: NativeSettingsAppearance
    let action: () -> Void
    @ViewBuilder let artwork: () -> Artwork

    var body: some View {
        Button(action: action) {
            VStack(spacing: 6) {
                artwork()
                    .frame(maxWidth: .infinity)
                    .frame(height: 64)
                    .clipShape(RoundedRectangle(cornerRadius: 9))
                    .overlay(alignment: .topTrailing) {
                        if isSelected {
                            Image(systemName: "checkmark")
                                .font(.system(size: 8, weight: .bold))
                                .foregroundStyle(appearance.onAccent)
                                .padding(4)
                                .background(appearance.accent, in: Circle())
                                .padding(4)
                        }
                    }
                    .overlay(RoundedRectangle(cornerRadius: 9).strokeBorder(
                        isSelected ? appearance.accent : appearance.rule, lineWidth: isSelected ? 2 : 1))
                Text(title)
                    .font(.system(size: 11, weight: isSelected ? .semibold : .regular))
                    .foregroundStyle(isSelected ? appearance.foreground : appearance.secondary)
                    .lineLimit(1)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(title)
        .accessibilityLabel(title)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

struct NativeThemeSwatch: View {
    let theme: NativeSettingsAppearance

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(verbatim: "Aa").font(.system(size: 19, weight: .semibold, design: .monospaced))
                Spacer(minLength: 3)
                Text(verbatim: "~/").font(.system(size: 11, weight: .semibold, design: .monospaced))
                    .padding(.horizontal, 5)
                    .padding(.vertical, 3)
                    .background(theme.terminalText.opacity(0.13), in: RoundedRectangle(cornerRadius: 4))
            }
            HStack(spacing: 3) {
                ForEach(Array(theme.paletteColors.prefix(8).enumerated()), id: \.offset) { _, color in
                    Capsule().fill(color).frame(maxWidth: .infinity).frame(height: 7)
                }
            }
        }
        .padding(9)
        .foregroundStyle(theme.terminalText)
        .frame(maxHeight: .infinity)
        .background(theme.terminalBackground)
        .accessibilityHidden(true)
    }
}

struct NativeThemeGallery: View {
    @ObservedObject var model: NativeSettingsModel
    let select: (String) -> Void
    let browse: () -> Void

    var body: some View {
        let value = model.localValue("theme") ?? ""
        let current = NativeSettingsPreview.themeName(value, scheme: model.previewColorScheme)
        VStack(alignment: .leading, spacing: 8) {
            if NativeSettingsPreview.themeName(value, scheme: .light) != NativeSettingsPreview.themeName(value, scheme: .dark) {
                Picker("Theme Preview Appearance", selection: Binding(
                    get: { model.previewColorScheme },
                    set: { model.showThemePreview(for: $0) })) {
                    Text("Light").tag(ColorScheme.light)
                    Text("Dark").tag(ColorScheme.dark)
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .frame(width: 164)
            }
            gallery(current: current)
        }
    }

    private func gallery(current: String) -> some View {
        let samples = ["Catppuccin Latte", "TokyoNight Day", "Catppuccin Mocha", "Dracula"]
        let visible = current.isEmpty ? samples : [current] + samples.filter { $0 != current }
        return ScrollView(.horizontal) {
            HStack(alignment: .top, spacing: 9) {
                NativeSettingsPreviewCard(title: String(localized: "Built-in Colors"), isSelected: current.isEmpty,
                                           appearance: model.appearance, action: { select("") }, artwork: {
                    NativeThemeSwatch(theme: NativeSettingsPreview.defaultTheme)
                })
                .frame(width: 116)
                ForEach(visible, id: \.self) { name in
                    if let appearance = (name == current ? model.themePreview : nil) ?? NativeSettingsPreview.bundledTheme(named: name) {
                        NativeSettingsPreviewCard(title: name, isSelected: current == name,
                                                   appearance: model.appearance, action: { select(name) }, artwork: {
                            NativeThemeSwatch(theme: appearance)
                        })
                        .frame(width: 116)
                    }
                }
                NativeSettingsPreviewCard(title: String(localized: "Browse Themes"), isSelected: false,
                                           appearance: model.appearance, action: browse) {
                    Image(systemName: "swatchpalette")
                        .font(.system(size: 23))
                        .foregroundStyle(model.appearance.accent)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background(model.appearance.control)
                }
                .frame(width: 94)
            }
            .padding(.bottom, 6)
        }
        .frame(height: 90)
    }
}

struct NativeAppIconPicker: NSViewRepresentable {
    let setting: NativeSetting
    @Binding var value: String
    @Binding var customPath: String
    @Environment(\.isEnabled) private var isEnabled

    func makeNSView(context: Context) -> NSPopUpButton {
        let button = NSPopUpButton(frame: .zero, pullsDown: false)
        button.font = .systemFont(ofSize: 13)
        button.setAccessibilityLabel(setting.title)
        Self.populate(button, with: setting.choices)
        button.target = context.coordinator
        button.action = #selector(Coordinator.selectItem(_:))
        return button
    }

    func updateNSView(_ button: NSPopUpButton, context: Context) {
        context.coordinator.value = $value
        context.coordinator.customPath = $customPath
        button.isEnabled = isEnabled
        context.coordinator.synchronizeSelection(button)
    }

    func makeCoordinator() -> Coordinator { Coordinator(value: $value, customPath: $customPath) }

    static func populate(_ button: NSPopUpButton, with choices: [NativeSetting.Choice]) {
        for choice in choices {
            if choice.id == "custom" { button.menu?.addItem(.separator()) }
            button.addItem(withTitle: choice.title)
            let item = button.lastItem
            item?.representedObject = choice.id
            item?.image = thumbnail(for: choice.id)
        }
    }

    private static func thumbnail(for id: String) -> NSImage? {
        let image: NSImage?
        switch id {
        case "official": image = NSImage(named: "AppIconImage")
        case "custom": image = NSImage(systemSymbolName: "photo", accessibilityDescription: nil)
        case "custom-style": image = NSImage(systemSymbolName: "paintpalette", accessibilityDescription: nil)
        default: image = Ghostty.MacOSIcon(rawValue: id)?.assetName.flatMap { NSImage(named: $0) }
        }
        guard let thumbnail = image?.copy() as? NSImage else { return nil }
        thumbnail.size = NSSize(width: 16, height: 16)
        return thumbnail
    }

    final class Coordinator: NSObject {
        var value: Binding<String>
        var customPath: Binding<String>

        init(value: Binding<String>, customPath: Binding<String>) {
            self.value = value
            self.customPath = customPath
        }

        @objc func selectItem(_ sender: NSPopUpButton) {
            guard let id = sender.selectedItem?.representedObject as? String else { return }
            guard id == "custom" else {
                value.wrappedValue = id
                return
            }

            synchronizeSelection(sender)
            guard let window = sender.window, window.attachedSheet == nil else { return }
            let panel = NSOpenPanel()
            panel.title = String(localized: "Choose App Icon")
            panel.allowedContentTypes = [UTType.png, .jpeg, UTType(filenameExtension: "icns")].compactMap { $0 }
            if !customPath.wrappedValue.isEmpty {
                let path = NSString(string: customPath.wrappedValue).expandingTildeInPath
                panel.directoryURL = URL(fileURLWithPath: path).deletingLastPathComponent()
            }
            panel.beginSheetModal(for: window) { [weak self] response in
                self?.finishCustomSelection(response == .OK ? panel.url : nil)
            }
        }

        func synchronizeSelection(_ button: NSPopUpButton) {
            let current = value.wrappedValue
            if button.selectedItem?.representedObject as? String != current {
                button.select(button.itemArray.first { $0.representedObject as? String == current })
            }
        }

        func finishCustomSelection(_ url: URL?) {
            guard let url else { return }
            customPath.wrappedValue = url.path
            value.wrappedValue = "custom"
        }
    }
}

struct NativeAppIconPreview: View {
    @ObservedObject var model: NativeSettingsModel
    let icon: String

    var body: some View {
        let hiddenFromDock = model.localValue("macos-hidden") == "always"
        VStack(spacing: 6) {
            NativeIconArtwork(model: model, icon: icon, size: 80)
                .shadow(color: .black.opacity(0.2), radius: 4, y: 2)
                .frame(width: 104, height: 100)
                .background(model.appearance.background, in: RoundedRectangle(cornerRadius: 9))
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("App Icon Preview")
            if hiddenFromDock {
                Label("Hidden in Dock", systemImage: "eye.slash")
                    .font(.system(size: 10))
                    .foregroundStyle(model.appearance.secondary)
                    .lineLimit(1)
            }
        }
    }
}

private struct NativeIconArtwork: View {
    @ObservedObject var model: NativeSettingsModel
    let icon: String
    let size: CGFloat
    @State private var rendered: NSImage?
    @State private var renderedSource: Source?

    private enum Source: Equatable {
        case asset(String)
        case file(String)
        case style(frame: String, ghost: String, screen: String)
    }

    private var source: Source {
        switch icon {
        case "custom":
            let path = model.localValue("macos-custom-icon") ?? ""
            if path.isEmpty {
                return .file(Ghostty.Config.userConfigDirectory.appendingPathComponent("Ghostty.icns").path)
            }
            return .file(NSString(string: path).expandingTildeInPath)
        case "custom-style":
            return .style(frame: model.localValue("macos-icon-frame") ?? "aluminum",
                          ghost: model.localValue("macos-icon-ghost-color") ?? "",
                          screen: model.localValue("macos-icon-screen-color") ?? "")
        default:
            return .asset(Ghostty.MacOSIcon(rawValue: icon)?.assetName ?? "AppIconImage")
        }
    }

    var body: some View {
        let source = source
        return Group {
            if let image = image(for: source) {
                Image(nsImage: image).resizable().scaledToFit()
            } else {
                Image(systemName: "photo").font(.system(size: 19))
                    .foregroundStyle(model.appearance.secondary)
            }
        }
        .frame(width: size, height: size)
        .task(id: source) {
            switch source {
            case .asset:
                rendered = nil
            case .file(let path):
                rendered = NSImage(contentsOfFile: path)
            case .style(let frame, let ghost, let screen):
                rendered = Self.styleImage(frame: frame, ghost: ghost, screen: screen)
            }
            renderedSource = source
        }
        .accessibilityHidden(true)
    }

    private func image(for source: Source) -> NSImage? {
        if case .asset(let name) = source { return NSImage(named: name) }
        return renderedSource == source ? rendered : nil
    }

    private static func styleImage(frame: String, ghost: String, screen: String) -> NSImage? {
        let config = Ghostty.Config(config: ghostty_config_new())
        let values = [("macos-icon-ghost-color", ghost), ("macos-icon-screen-color", screen)]
            .filter { !$0.1.isEmpty && $0.1.utf8.count < 4000 && !$0.1.utf8.contains { [0, 10, 13].contains($0) } }
        if !values.isEmpty {
            try? NativeSettingsConfig.validateWithGhostty(values.map { "\($0.0) = \($0.1)" }.joined(separator: "\n"), config: config)
        }
        let colors = config.macosIconScreenColor ?? [
            NSColor(srgbRed: 0.24, green: 0.42, blue: 0.68, alpha: 1),
            NSColor(srgbRed: 0.08, green: 0.16, blue: 0.32, alpha: 1),
        ]
        let frame = Ghostty.MacOSIconFrame(rawValue: frame) ?? .aluminum
        return ColorizedGhosttyIcon(screenColors: colors, ghostColor: config.macosIconGhostColor ?? .white, frame: frame)
            .makeImage(in: .main)
    }
}

struct NativeWindowPreview: View {
    @ObservedObject var model: NativeSettingsModel
    let setting: NativeSetting

    var body: some View {
        HStack(spacing: 9) {
            ForEach(setting.choices) { choice in
                NativeSettingsPreviewCard(title: choice.title, isSelected: choice.id == model.value(for: setting),
                                           appearance: model.appearance, action: { model.setValue(choice.id, for: setting) }, artwork: {
                    let mode = setting.id == "window-theme" ? choice.id : model.localValue("window-theme") ?? "auto"
                    let titlebar = setting.id == "macos-titlebar-style" ? choice.id : "native"
                    WindowThumbnail(mode: mode, chrome: NativeWindowPreviewChrome(model: model, style: titlebar),
                                    model: model, showsAppearanceSource: setting.id == "window-theme")
                })
            }
        }
    }
}

struct NativeWindowPreviewChrome {
    let style: String
    let decorations: Bool
    let showsButtons: Bool
    let showsProxyIcon: Bool
    let showsShadow: Bool

    var hasTitlebar: Bool { decorations && style != "hidden" }

    init(model: NativeSettingsModel, style: String) {
        self.style = style
        decorations = model.localValue("window-decoration") != "none"
        showsButtons = decorations && style != "hidden" && model.localValue("macos-window-buttons") != "hidden"
        showsProxyIcon = decorations && style == "native" && model.localValue("macos-titlebar-proxy-icon") != "hidden"
        showsShadow = model.localValue("macos-window-shadow") != "false"
    }
}

private struct WindowThumbnail: View {
    let mode: String
    let chrome: NativeWindowPreviewChrome
    let model: NativeSettingsModel
    let showsAppearanceSource: Bool

    private var theme: NativeSettingsAppearance { model.themePreview ?? model.appearance }
    private var terminalBackground: Color {
        model.localValue("background").flatMap(NativeSettingsAppearance.color) ?? theme.terminalBackground
    }
    private var terminalText: Color {
        model.localValue("foreground").flatMap(NativeSettingsAppearance.color) ?? theme.terminalText
    }
    private var isDarkTerminal: Bool {
        let background = NSColor(terminalBackground)
        return NativeSettingsAppearance.contrast(.white, background) >= NativeSettingsAppearance.contrast(.black, background)
    }

    var body: some View {
        ZStack {
            LinearGradient(colors: [theme.selection, theme.sidebar], startPoint: .topLeading, endPoint: .bottomTrailing)
            HStack(spacing: 0) {
                RoundedRectangle(cornerRadius: 8).fill(theme.accent.opacity(0.15)).frame(width: 32).rotationEffect(.degrees(22))
                Spacer(minLength: 0)
            }
            let followsTerminal = chrome.style == "transparent" || chrome.style == "tabs"
            if showsAppearanceSource && mode == "auto" {
                HStack(spacing: 4) {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(terminalBackground)
                        .overlay(RoundedRectangle(cornerRadius: 4).strokeBorder(terminalText.opacity(0.65)))
                        .frame(width: 14, height: 16)
                    Image(systemName: "arrow.right").font(.system(size: 8, weight: .semibold))
                        .foregroundStyle(theme.secondary)
                    window(dark: isDarkTerminal, width: 51)
                }
            } else if showsAppearanceSource && mode == "system" {
                HStack(spacing: 6) { window(dark: false, width: 35); window(dark: true, width: 35) }
            } else {
                let dark = if followsTerminal || mode == "auto" {
                    isDarkTerminal
                } else if mode == "system" {
                    NSApp.effectiveAppearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
                } else {
                    mode == "dark"
                }
                window(dark: dark, width: 72)
            }
        }
        .accessibilityHidden(true)
    }

    private func window(dark: Bool, width: CGFloat) -> some View {
        let titlebar = dark ? Color(white: 0.19) : Color(white: 0.96)
        let title = dark ? Color.white.opacity(0.7) : Color.black.opacity(0.55)
        return VStack(alignment: .leading, spacing: 4) {
            if chrome.hasTitlebar {
                ZStack {
                    HStack(spacing: 2) {
                        if chrome.showsButtons {
                            ForEach([Color.red, .orange, .green], id: \.self) { color in
                                Circle().fill(color.opacity(0.9)).frame(width: 3, height: 3)
                            }
                        }
                        Spacer(minLength: 1)
                        if chrome.style == "tabs" {
                            Capsule().fill(title.opacity(0.55)).frame(width: width * 0.29, height: 4)
                        }
                    }
                    .padding(.horizontal, 4)
                    if chrome.showsProxyIcon {
                        Image(systemName: "folder.fill")
                            .font(.system(size: 6, weight: .semibold))
                            .foregroundStyle(title)
                            .offset(x: chrome.showsButtons && width < 55 ? 5 : 0)
                    }
                }
                .frame(height: 12)
                .background(chrome.style == "native" ? titlebar : .clear)
            }
            VStack(alignment: .leading, spacing: 4) {
                Capsule().fill(terminalText.opacity(0.76)).frame(width: width * 0.42, height: 2)
                Capsule().fill(terminalText.opacity(0.36)).frame(width: width * 0.26, height: 2)
            }
            .padding(.horizontal, 6)
            Spacer(minLength: 1)
        }
        .padding(.top, chrome.hasTitlebar ? 0 : 8)
        .frame(width: width, height: 38)
        .background(terminalBackground.opacity(NativeSettingsPreview.opacity(model.localValue("background-opacity"))))
        .clipShape(RoundedRectangle(cornerRadius: chrome.decorations ? 5 : 2))
        .overlay(RoundedRectangle(cornerRadius: chrome.decorations ? 5 : 2).strokeBorder(title.opacity(0.5)))
        .shadow(color: .black.opacity(chrome.showsShadow ? 0.68 : 0), radius: 4, y: 3)
    }
}

struct NativeSettingsBackgroundPreview: View {
    @ObservedObject var model: NativeSettingsModel
    @State private var image: NSImage?

    private var imageURL: URL? {
        guard var path = model.localValue("background-image"), !path.isEmpty else { return nil }
        if path.hasPrefix("?") { path.removeFirst() }
        path = NSString(string: path).expandingTildeInPath
        if path.hasPrefix("/") { return URL(fileURLWithPath: path) }
        return model.snapshot?.url.deletingLastPathComponent().appendingPathComponent(path)
    }

    var body: some View {
        let appearance = model.themePreview ?? model.appearance
        let background = model.localValue("background").flatMap(NativeSettingsAppearance.color) ?? appearance.terminalBackground
        let foreground = model.localValue("foreground").flatMap(NativeSettingsAppearance.color) ?? appearance.terminalText
        let opacity = NativeSettingsPreview.opacity(model.localValue("background-opacity"))
        let blur = model.localValue("background-blur") ?? "false"
        let blurRadius = Double(blur) ?? (blur == "false" ? 0 : blur == "macos-glass-clear" ? 2 : 12)
        ZStack(alignment: .leading) {
            LinearGradient(colors: [appearance.accent.opacity(0.7), appearance.sidebar, appearance.accent.opacity(0.32)],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
            HStack(spacing: 8) {
                ForEach(0..<5) { _ in
                    RoundedRectangle(cornerRadius: 10).fill(appearance.accent.opacity(0.22))
                        .frame(maxWidth: .infinity)
                        .rotationEffect(.degrees(14))
                }
            }
            .padding(.horizontal, 30)
            .blur(radius: min(max(blurRadius.isFinite ? blurRadius : 0, 0), 18))
            background.opacity(opacity)
            if let image { backgroundImage(image, opacity: opacity) }
            Text(verbatim: "~/projects ❯ echo PaneJet")
                .font(.system(size: 13, weight: .medium, design: .monospaced))
                .foregroundStyle(foreground)
                .padding(.horizontal, 12)
        }
        .frame(height: 82)
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(model.appearance.rule))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Background Preview")
        .task(id: imageURL) {
            image = imageURL.flatMap { NSImage(contentsOf: $0) }
        }
    }

    private func backgroundImage(_ image: NSImage, opacity: Double) -> some View {
        let visual = Image(nsImage: image)
        let ratio = Double(model.localValue("background-image-opacity") ?? "1") ?? 1
        let position = model.localValue("background-image-position") ?? "center"
        let fit = model.localValue("background-image-fit") ?? "contain"
        let repeats = model.localValue("background-image-repeat") == "true"
        return Canvas { context, size in
            let source = image.size
            guard source.width > 0, source.height > 0, size.width > 0, size.height > 0 else { return }
            let widthScale = size.width / source.width
            let heightScale = size.height / source.height
            let scale = fit == "cover" ? max(widthScale, heightScale) : fit == "none" ? 1 : min(widthScale, heightScale)
            let target = fit == "stretch" ? size : CGSize(width: source.width * scale, height: source.height * scale)
            let x = position.hasSuffix("left") ? 0 : position.hasSuffix("right") ? 1.0 : 0.5
            let y = position.hasPrefix("top") ? 0 : position.hasPrefix("bottom") ? 1.0 : 0.5
            let origin = CGPoint(x: (size.width - target.width) * x, y: (size.height - target.height) * y)
            if repeats && fit != "stretch" {
                var tiles = context
                tiles.translateBy(x: origin.x, y: origin.y)
                tiles.scaleBy(x: scale, y: scale)
                let bounds = CGRect(x: -origin.x / scale, y: -origin.y / scale, width: size.width / scale, height: size.height / scale)
                tiles.fill(Path(bounds), with: .tiledImage(visual))
            } else {
                context.draw(visual, in: CGRect(origin: origin, size: target))
            }
        }
        .opacity(min(max((ratio.isFinite ? ratio : 1) * opacity, 0), 1))
    }
}
