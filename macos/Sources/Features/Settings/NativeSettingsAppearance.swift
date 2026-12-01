import AppKit
import GhosttyKit
import SwiftUI

struct NativeSettingsAppearance {
    let background: Color
    let sidebar: Color
    let card: Color
    let control: Color
    let rule: Color
    let foreground: Color
    let secondary: Color
    let accent: Color
    let onAccent: Color
    let selection: Color
    let scheme: ColorScheme
    let terminalBackground: Color
    let terminalText: Color
    let paletteColors: [Color]
    let cursorColor: String?
    let cursorText: String?

    init(_ config: Ghostty.Config? = nil) {
        func read(_ key: String, from pointer: ghostty_config_t) -> NSColor? {
            var value = ghostty_config_color_s()
            guard ghostty_config_get(pointer, &value, key, UInt(key.utf8.count)) else { return nil }
            return NSColor(ghostty: value)
        }

        var ansi: [NSColor] = []
        if let pointer = config?.config {
            var palette = ghostty_config_palette_s()
            if ghostty_config_get(pointer, &palette, "palette", 7) {
                ansi = withUnsafeBytes(of: palette.colors) { bytes in
                    bytes.bindMemory(to: ghostty_config_color_s.self).prefix(16).map { NSColor(ghostty: $0) }
                }
            }
        }

        let base = config?.config.flatMap { read("background", from: $0) } ?? NSColor(srgbRed: 0.16, green: 0.17, blue: 0.2, alpha: 1)
        let text = config?.config.flatMap { read("foreground", from: $0) } ?? NSColor.white
        let dark = Self.luminance(base) < 0.179
        func surface(_ darkHex: UInt32, _ lightHex: UInt32) -> NSColor {
            Self.mix(Self.rgb(dark ? darkHex : lightHex), base, 0.035)
        }

        let canvas = surface(0x222323, 0xf3f4f2)
        let panel = surface(0x2b2d2c, 0xfcfcfa)
        let fields = surface(0x3a3c3b, 0xe5e8e4)
        let ink = Self.rgb(dark ? 0xf0f1ee : 0x222722)
        let muted = Self.rgb(dark ? 0xbdc1bd : 0x505951)
        let accessibleAccent = Self.legibleColor(ansi.count > 4 ? ansi[4] : ink, against: [canvas, panel, fields], toward: ink)
        background = Color(nsColor: canvas)
        sidebar = Color(nsColor: surface(0x262827, 0xebeeea))
        card = Color(nsColor: panel)
        control = Color(nsColor: fields)
        rule = Color(nsColor: surface(0x454946, 0xd2d8d1))
        foreground = Color(nsColor: ink)
        secondary = Color(nsColor: muted)
        accent = Color(nsColor: accessibleAccent)
        onAccent = Self.contrast(accessibleAccent, .white) >= Self.contrast(accessibleAccent, .black) ? .white : .black
        selection = Color(nsColor: Self.mix(fields, accessibleAccent, 0.10))
        scheme = dark ? .dark : .light
        terminalBackground = Color(nsColor: base)
        terminalText = Color(nsColor: text)
        paletteColors = ansi.map { Color(nsColor: $0) }
        let entries = config?.config.map { Ghostty.AllocatedString(ghostty_config_format($0)).string } ?? ""
        func cursorValue(_ key: String) -> String? {
            let prefix = key + " = "
            guard let line = entries.split(separator: "\n").first(where: { $0.hasPrefix(prefix) }),
                  line.count > prefix.count else { return nil }
            return String(line.dropFirst(prefix.count))
        }
        cursorColor = cursorValue("cursor-color")
        cursorText = cursorValue("cursor-text")
    }

    static func color(_ string: String) -> Color? {
        let hex = string.hasPrefix("#") ? String(string.dropFirst()) : string
        guard hex.count == 6, let rgb = UInt32(hex, radix: 16) else { return nil }
        return Color(nsColor: Self.rgb(rgb))
    }

    private static func rgb(_ hex: UInt32) -> NSColor {
        NSColor(srgbRed: Double(hex >> 16) / 255, green: Double(hex >> 8 & 255) / 255, blue: Double(hex & 255) / 255, alpha: 1)
    }

    static func hex(_ color: Color) -> String? {
        guard let rgb = NSColor(color).usingColorSpace(.sRGB) else { return nil }
        let components = [rgb.redComponent, rgb.greenComponent, rgb.blueComponent].map { Int(($0 * 255).clamped(to: 0...255).rounded()) }
        return String(format: "#%02x%02x%02x", components[0], components[1], components[2])
    }

    private static func mix(_ lhs: NSColor, _ rhs: NSColor, _ fraction: CGFloat) -> NSColor {
        lhs.blended(withFraction: fraction, of: rhs) ?? lhs
    }

    private static func luminance(_ color: NSColor) -> Double {
        guard let rgb = color.usingColorSpace(.sRGB) else { return 0 }
        let channels = [rgb.redComponent, rgb.greenComponent, rgb.blueComponent].map { value in
            value <= 0.04045 ? value / 12.92 : pow((value + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * channels[0] + 0.7152 * channels[1] + 0.0722 * channels[2]
    }

    static func contrast(_ lhs: NSColor, _ rhs: NSColor) -> Double {
        let a = luminance(lhs) + 0.05
        let b = luminance(rhs) + 0.05
        return max(a, b) / min(a, b)
    }

    private static func legibleColor(_ color: NSColor, against backgrounds: [NSColor], toward foreground: NSColor) -> NSColor {
        for step in 0..<10 {
            let candidate = mix(color, foreground, CGFloat(step) / 10)
            if backgrounds.allSatisfy({ contrast(candidate, $0) >= 4.5 }) { return candidate }
        }
        return foreground
    }
}
