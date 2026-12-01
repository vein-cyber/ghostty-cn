import AppKit
import CoreText
import GhosttyKit
import SwiftUI

struct NativeSettingsPreview: View {
    enum Kind { case typography, terminal, cursor }

    @ObservedObject var model: NativeSettingsModel
    let kind: Kind
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var start = Date.now

    private var appearance: NativeSettingsAppearance { model.themePreview ?? model.appearance }
    private var background: Color { color("background", fallback: appearance.terminalBackground) }
    private var foreground: Color { color("foreground", fallback: appearance.terminalText) }
    private var colors: [Color] {
        var result = appearance.paletteColors
        for entry in model.entries(for: "palette") {
            let pieces = entry.value.split(separator: "=", maxSplits: 1)
            guard pieces.count == 2, let index = Int(pieces[0].trimmingCharacters(in: .whitespaces)),
                  result.indices.contains(index),
                  let color = NativeSettingsAppearance.color(pieces[1].trimmingCharacters(in: .whitespaces)) else { continue }
            result[index] = color
        }
        return result
    }

    private func color(_ key: String, fallback: Color) -> Color {
        model.localValue(key).flatMap(NativeSettingsAppearance.color) ?? fallback
    }

    private var fontSize: CGFloat {
        let requested = model.localValue("font-size").flatMap(Double.init) ?? 13
        return requested.isFinite ? min(max(requested, 7), 44) : 13
    }

    private func sampleFont(bold: Bool = false) -> Font {
        let base = preferredFont("font-family")
        let family = bold ? preferredFont("font-family-bold") ?? base : base
        let styleKey = bold ? "font-style-bold" : "font-style"
        let style = model.localValue(styleKey)?.trimmingCharacters(in: .whitespaces) ?? ""
        let wantsBold = bold && style != "false"
        if let family {
            if !style.isEmpty, style != "default", style != "false",
               let member = NSFontManager.shared.availableMembers(ofFontFamily: family)?.first(where: {
                   ($0[1] as? String)?.caseInsensitiveCompare(style) == .orderedSame
               }), let name = member.first as? String {
                return variedFont(name, bold: bold)
            }
            if let font = NSFontManager.shared.font(withFamily: family,
                traits: wantsBold ? .boldFontMask : [], weight: wantsBold ? 9 : 5, size: fontSize) {
                return variedFont(font.fontName, bold: bold)
            }
        }
        let strength = Int(model.localValue("font-thicken-strength") ?? "255") ?? 255
        let thickened = model.localValue("font-thicken") == "true" && strength >= 128
        return .system(size: fontSize, weight: wantsBold ? .bold : (thickened ? .medium : .regular), design: .monospaced)
    }

    private func variedFont(_ name: String, bold: Bool) -> Font {
        let key = bold ? "font-variation-bold" : "font-variation"
        let font = CTFontCreateWithName(name as CFString, fontSize, nil)
        var descriptor = CTFontCopyFontDescriptor(font)
        let values = model.entries(for: key).map(\.value)
        for value in values.suffix(from: values.lastIndex(of: "").map { $0 + 1 } ?? 0) {
            let parts = value.split(separator: "=", maxSplits: 1)
            guard parts.count == 2, let axis = parts[0].data(using: .ascii), axis.count == 4,
                  let coordinate = Double(parts[1].trimmingCharacters(in: .whitespaces)), coordinate.isFinite else { continue }
            let identifier = axis.reduce(UInt32(0)) { ($0 << 8) | UInt32($1) }
            descriptor = CTFontDescriptorCreateCopyWithVariation(descriptor, NSNumber(value: identifier), coordinate)
        }
        return Font(CTFontCreateWithFontDescriptor(descriptor, fontSize, nil))
    }

    private func preferredFont(_ key: String) -> String? {
        let names = model.entries(for: key).map { $0.value.trimmingCharacters(in: .whitespaces) }
        let current = names.suffix(from: names.lastIndex(of: "").map { $0 + 1 } ?? 0)
        return current.first { !$0.isEmpty && NSFontManager.shared.availableMembers(ofFontFamily: $0) != nil }
    }

    private func metric(_ key: String) -> CGFloat {
        guard let raw = model.localValue(key)?.trimmingCharacters(in: .whitespaces) else { return 0 }
        let value = Double(raw.hasSuffix("%") ? String(raw.dropLast()) : raw) ?? 0
        guard value.isFinite else { return 0 }
        return min(max(raw.hasSuffix("%") ? value * fontSize / 100 : value, -12), 20)
    }

    var body: some View {
        Group {
            switch kind {
            case .typography:
                VStack(alignment: .leading, spacing: max(0, 5 + metric("adjust-cell-height"))) {
                    Text(verbatim: "❯  printf '%s\\n' 'GhosttyCN'")
                    Text(verbatim: "Aa  0123456789  →  !=  ===").font(sampleFont(bold: true))
                    Text(verbatim: "中文字体 · 等宽字符")
                }
                .tracking(metric("adjust-cell-width"))
                .baselineOffset(metric("adjust-font-baseline"))
                .padding(.top, max(0, metric("adjust-font-baseline")))
                .padding(.bottom, max(0, -metric("adjust-font-baseline")))
            case .terminal:
                VStack(alignment: .leading, spacing: 10) {
                    Text(verbatim: "❯  printf '%s\\n' 'GhosttyCN'")
                    Text(verbatim: "GhosttyCN").font(sampleFont(bold: true))
                    HStack(spacing: 4) {
                        ForEach(colors.indices, id: \.self) { index in
                            RoundedRectangle(cornerRadius: 3).fill(colors[index]).frame(maxWidth: 22).frame(height: 9)
                        }
                    }
                }
            case .cursor:
                if model.localValue("cursor-style-blink") != "false" && !reduceMotion {
                    TimelineView(.periodic(from: start, by: 0.55)) { context in
                        cursorLine(visible: Int(max(0, context.date.timeIntervalSince(start)) / 0.55).isMultiple(of: 2))
                    }
                } else {
                    cursorLine(visible: true)
                }
            }
        }
        .font(sampleFont())
        .foregroundStyle(foreground)
        .lineLimit(1)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(background, in: RoundedRectangle(cornerRadius: 8))
        .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(model.appearance.rule))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(kind == .cursor ? String(localized: "Cursor Preview") :
            kind == .typography ? String(localized: "Font Preview") : String(localized: "Terminal Preview"))
    }

    private func cursorLine(visible: Bool) -> some View {
        let width = max(4, fontSize * 0.62 + metric("adjust-cell-width"))
        let height = max(8, fontSize * 1.17 + metric("adjust-cell-height"))
        let tint = cursorColor(model.localValue("cursor-color") ?? appearance.cursorColor, fallback: foreground)
        let ink = cursorColor(model.localValue("cursor-text") ?? appearance.cursorText, fallback: background)
        let alpha = visible ? Self.opacity(model.localValue("cursor-opacity")) : 0
        let style = model.localValue("cursor-style") ?? "block"
        return HStack(spacing: 4) {
            Text(verbatim: "~/projects ❯ echo ")
            ZStack(alignment: .leading) {
                Text(verbatim: "a").frame(width: width, height: height)
                Group {
                    switch style {
                    case "bar":
                        Rectangle().fill(tint).frame(width: 2, height: height)
                    case "underline":
                        Rectangle().fill(tint).frame(height: 2).frame(height: height, alignment: .bottom)
                    case "block_hollow":
                        Rectangle().strokeBorder(tint, lineWidth: 1)
                    default:
                        Rectangle().fill(tint).overlay { Text(verbatim: "a").foregroundStyle(ink) }
                    }
                }
                .frame(width: width, height: height, alignment: .leading)
                .opacity(alpha)
            }
        }
    }

    private func cursorColor(_ raw: String?, fallback: Color) -> Color {
        switch raw {
        case "cell-foreground": foreground
        case "cell-background": background
        case let raw?: NativeSettingsAppearance.color(raw) ?? fallback
        default: fallback
        }
    }

    static func opacity(_ raw: String?) -> Double {
        guard let raw, let value = Double(raw), value.isFinite else { return 1 }
        return min(max(value, 0), 1)
    }

    static var themesDirectory: URL? {
        Bundle.main.resourceURL?.appendingPathComponent("ghostty/themes", isDirectory: true)
    }

    static let themeNames: [String] = {
        guard let directory = themesDirectory else { return [] }
        return ((try? FileManager.default.contentsOfDirectory(atPath: directory.path)) ?? [])
            .filter { !$0.hasPrefix(".") }
            .sorted { $0.localizedStandardCompare($1) == .orderedAscending }
    }()

    static let defaultTheme = NativeSettingsAppearance(Ghostty.Config(config: ghostty_config_new()))

    private final class ThemeAppearance {
        let value: NativeSettingsAppearance
        init(_ value: NativeSettingsAppearance) { self.value = value }
    }

    private static let themeCache: NSCache<NSString, ThemeAppearance> = {
        let cache = NSCache<NSString, ThemeAppearance>()
        cache.countLimit = 72
        return cache
    }()

    static func bundledTheme(named name: String) -> NativeSettingsAppearance? {
        if let cached = themeCache.object(forKey: name as NSString) { return cached.value }
        guard themeNames.contains(name), let directory = themesDirectory,
              let appearance = loadTheme(at: directory.appendingPathComponent(name)) else { return nil }
        themeCache.setObject(ThemeAppearance(appearance), forKey: name as NSString)
        return appearance
    }

    static func themeAppearance(_ value: String, scheme: ColorScheme) -> NativeSettingsAppearance? {
        let name = themeName(value, scheme: scheme)
        guard !name.isEmpty else { return defaultTheme }
        let path = NSString(string: name).expandingTildeInPath
        if path.hasPrefix("/") { return loadTheme(at: URL(fileURLWithPath: path)) }
        guard !name.contains("/") else { return nil }
        let xdg = ProcessInfo.processInfo.environment["XDG_CONFIG_HOME"]
        let directory = xdg.flatMap { $0.hasPrefix("/") ? URL(fileURLWithPath: $0) : nil }
            ?? FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".config")
        if let userTheme = loadTheme(at: directory.appendingPathComponent("ghostty/themes").appendingPathComponent(name)) {
            return userTheme
        }
        return bundledTheme(named: name)
    }

    static func themeName(_ value: String, scheme: ColorScheme) -> String {
        let prefix = scheme == .dark ? "dark:" : "light:"
        let parts = value.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }
        return parts.first(where: { $0.hasPrefix(prefix) }).map {
            $0.dropFirst(prefix.count).trimmingCharacters(in: .whitespaces)
        } ?? value.trimmingCharacters(in: .whitespaces)
    }

    static func replacingTheme(_ value: String, with selection: String, scheme: ColorScheme) -> String {
        guard !selection.isEmpty else { return "" }
        let light = themeName(value, scheme: .light)
        let dark = themeName(value, scheme: .dark)
        guard light != dark, !light.isEmpty, !dark.isEmpty else { return selection }
        return scheme == .dark ? "light:\(light),dark:\(selection)" : "light:\(selection),dark:\(dark)"
    }

    private static func loadTheme(at url: URL) -> NativeSettingsAppearance? {
        guard (try? url.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile) == true else { return nil }
        let config = Ghostty.Config(config: ghostty_config_new())
        guard let pointer = config.config else { return nil }
        ghostty_config_load_file(pointer, url.path)
        guard config.errors.isEmpty else { return nil }
        return NativeSettingsAppearance(config)
    }
}
