import Foundation
import GhosttyKit

/// Updates the last local assignment for a scalar and removes all its assignments when reset.
struct NativeSettingsConfig {
    private static let bom = Data([0xef, 0xbb, 0xbf])
    private static let lf: UInt8 = 0x0a
    private static let cr: UInt8 = 0x0d
    private static let disabledShortcutComment = "# GhosttyCN disabled shortcut: "

    enum EditError: LocalizedError {
        case unreadable
        case validationUnavailable
        case changedOnDisk
        case invalidValue(String)
        case validationFailed(String)
        case tooLarge
        case backupUnavailable

        var errorDescription: String? {
            switch self {
            case .unreadable:
                String(localized: "The configuration must be a UTF-8 text file.")
            case .validationUnavailable:
                String(localized: "Could not validate the configuration.")
            case .changedOnDisk:
                String(localized: "The configuration changed on disk. Reload it before saving.")
            case .invalidValue(let key):
                String(localized: "Enter a valid value for \(key).")
            case .validationFailed(let message):
                message
            case .tooLarge:
                String(localized: "The generated configuration is too large.")
            case .backupUnavailable:
                String(localized: "The configuration backup is unavailable.")
            }
        }
    }

    let url: URL
    private let target: URL
    private let original: Data?
    let values: [String: String]
    static let repeatedKeys = Set(NativeSettingsSection.all.flatMap(\.repeated).map(\.id)).union(["keybind"])
    let repeatedValues: [String: [String]]
    let disabledShortcutHistory: [Int: [String]]
    var backups: NativeSettingsBackups { NativeSettingsBackups(for: target) }

    struct Entry: Identifiable, Equatable {
        let id = UUID()
        let originalIndex: Int?
        var value: String
        var disabledBinding: [String]?
    }

    init(url: URL) throws {
        let target = url.resolvingSymlinksInPath()
        let original = try Self.read(target)
        if let original, String(data: original, encoding: .utf8) == nil {
            throw EditError.unreadable
        }
        self.url = url
        self.target = target
        self.original = original
        let lines = Self.lines(in: original ?? Data())
        let assignments = lines.compactMap(Assignment.init)
        var history: [Int: [String]] = [:]
        var keybindIndex = 0
        for index in lines.indices where Assignment(lines[index])?.key == "keybind" {
            defer { keybindIndex += 1 }
            let chunks = lines[..<index].reversed().lazy.map {
                String(bytes: $0, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            }.prefix { $0.hasPrefix(Self.disabledShortcutComment) }
            let encoded = chunks.reversed().map { $0.dropFirst(Self.disabledShortcutComment.count) }.joined(separator: "")
            guard !encoded.isEmpty, let data = Data(base64Encoded: encoded),
                  let binding = try? JSONDecoder().decode([String].self, from: data), !binding.isEmpty else { continue }
            history[keybindIndex] = binding
        }
        self.disabledShortcutHistory = history
        self.repeatedValues = assignments.reduce(into: [:]) { values, assignment in
            if Self.repeatedKeys.contains(assignment.key) {
                values[assignment.key, default: []].append(assignment.value)
            }
        }
        self.values = assignments.reduce(into: [:]) { values, assignment in
            values[assignment.key] = assignment.value
        }
    }

    func save(changes: [String: String], repeated editedEntries: [String: [Entry]] = [:]) throws -> Self {
        guard !changes.isEmpty || !editedEntries.isEmpty else { return self }
        for (key, value) in changes {
            guard !Self.repeatedKeys.contains(key),
                  let first = key.first, first.isASCII, first.isLetter,
                  key.allSatisfy({ $0.isASCII && ($0.isLetter || $0.isNumber || $0 == "-") }),
                  key.utf8.count + Self.serialized(value).utf8.count + 3 < 4094,
                  !value.utf8.contains(where: { $0 == 0 || $0 == Self.lf || $0 == Self.cr }) else {
                throw EditError.invalidValue(key)
            }
            guard !value.isEmpty else { continue }
            switch key {
            case "font-size":
                guard let size = Float(value), size.isFinite, size > 0 else { throw EditError.invalidValue(key) }
            case "background-opacity", "cursor-opacity", "bell-audio-volume":
                guard let opacity = Double(value), (0...1).contains(opacity) else { throw EditError.invalidValue(key) }
            default:
                break
            }
        }
        var entries = changes.keys.sorted().map { "\($0) = \(Self.serialized(changes[$0, default: ""]))" }
        for (key, edited) in editedEntries {
            guard Self.repeatedKeys.contains(key) else { throw EditError.invalidValue(key) }
            let values = repeatedValues[key, default: []]
            for entry in edited {
                let index = entry.originalIndex
                guard index.map(values.indices.contains) ?? true,
                      key.utf8.count + Self.serialized(entry.value).utf8.count + 3 < 4094,
                      !entry.value.trimmingCharacters(in: .whitespaces).isEmpty || index.map({ values[$0] }) == entry.value,
                      !entry.value.utf8.contains(where: { $0 == 0 || $0 == Self.lf || $0 == Self.cr }) else {
                    throw EditError.invalidValue(key)
                }
                entries.append("\(key) = \(Self.serialized(entry.value))")
            }
        }
        if !entries.isEmpty {
            let text = entries.joined(separator: "\n")
            guard text.utf8.count <= 2 * 1_024 * 1_024 else { throw EditError.tooLarge }
            try Self.validateWithGhostty(text)
        }
        return try replace(with: Self.updating(original ?? Data(), with: changes, repeated: editedEntries))
    }

    func restore(_ version: NativeSettingsBackups.Version) throws -> Self {
        try assertUnchanged()
        let contents = try backups.contents(of: version)
        guard String(data: contents, encoding: .utf8) != nil else { throw EditError.unreadable }
        return try replace(with: contents)
    }

    private func replace(with contents: Data) throws -> Self {
        try assertUnchanged()
        guard contents != (original ?? Data()) else { return self }
        try FileManager.default.createDirectory(at: target.deletingLastPathComponent(), withIntermediateDirectories: true)
        try backups.record(original ?? Data()) {
            try assertUnchanged()
            try contents.write(to: target, options: .atomic)
        }
        return try Self(url: url)
    }

    private func assertUnchanged() throws {
        guard url.resolvingSymlinksInPath() == target, try Self.read(target) == original else {
            throw EditError.changedOnDisk
        }
    }

    private static func read(_ url: URL) throws -> Data? {
        let fileManager = FileManager.default
        let attributes: [FileAttributeKey: Any]
        do {
            attributes = try fileManager.attributesOfItem(atPath: url.path)
        } catch let error as NSError where error.domain == NSCocoaErrorDomain &&
                (error.code == NSFileNoSuchFileError || error.code == NSFileReadNoSuchFileError) {
            return nil
        }
        guard attributes[.type] as? FileAttributeType == .typeRegular else { throw EditError.unreadable }
        return try Data(contentsOf: url)
    }

    static func validateWithGhostty(_ text: String, config: Ghostty.Config? = nil) throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try (text + "\n").write(to: url, atomically: true, encoding: .utf8)
        defer { try? FileManager.default.removeItem(at: url) }

        let config = config ?? Ghostty.Config(config: ghostty_config_new())
        guard let pointer = config.config else { throw EditError.validationUnavailable }
        let existingErrors = config.errors.count
        ghostty_config_load_file(pointer, url.path)
        if config.errors.count > existingErrors {
            let errors = config.errors.dropFirst(existingErrors).map { $0.replacingOccurrences(of: url.path + ":", with: "") }
            throw EditError.validationFailed(errors.joined(separator: "\n"))
        }
    }

    private static func lines(in data: Data) -> [Data] {
        let body = data.starts(with: bom) ? data.dropFirst(bom.count) : data[...]
        return body.split(separator: lf, omittingEmptySubsequences: false).map { Data($0) }
    }

    private static func updating(_ original: Data, with changes: [String: String], repeated: [String: [Entry]]) -> Data {
        let lines = lines(in: original)
        var remaining = changes.filter { !$0.value.isEmpty }
        var updated = Array(lines.indices.reversed().compactMap { index -> Data? in
            let line = lines[index]
            guard let assignment = Assignment(line) else { return line }
            if changes[assignment.key] == "" {
                // Keep the preceding line ending when the last assignment has no newline.
                return index == lines.count - 1 ? Data() : nil
            }
            guard let value = remaining.removeValue(forKey: assignment.key) else { return line }
            var result = line
            result.replaceSubrange(assignment.valueRange, with: serialized(value).utf8)
            return result
        }.reversed())

        if !repeated.isEmpty {
            let kept = repeated.mapValues { entries in
                Dictionary(uniqueKeysWithValues: entries.compactMap { entry in
                    entry.originalIndex.map { ($0, entry.value) }
                })
            }
            var ordinals: [String: Int] = [:]
            updated = updated.compactMap { line in
                guard let assignment = Assignment(line), let values = kept[assignment.key] else { return line }
                let ordinal = ordinals[assignment.key, default: 0]
                ordinals[assignment.key] = ordinal + 1
                guard let value = values[ordinal] else { return nil }
                guard value != assignment.value else { return line }
                var result = line
                result.replaceSubrange(assignment.valueRange, with: serialized(value).utf8)
                return result
            }
        }

        let prefix = original.starts(with: bom) ? bom : Data()
        var result = prefix
        for (index, line) in updated.enumerated() {
            if index > 0 { result.append(lf) }
            result.append(line)
        }
        let appended = remaining.keys.sorted().map { "\($0) = \(serialized(remaining[$0, default: ""]))" } +
            repeated.keys.sorted().flatMap { key in
                repeated[key, default: []].filter { $0.originalIndex == nil }.flatMap { entry -> [String] in
                    let line = "\(key) = \(serialized(entry.value))"
                    guard key == "keybind", let binding = entry.disabledBinding,
                          let encoded = try? JSONEncoder().encode(binding) else { return [line] }
                    let characters = Array(encoded.base64EncodedString())
                    let comments = stride(from: 0, to: characters.count, by: 900).map { index in
                        disabledShortcutComment + String(characters[index..<min(index + 900, characters.count)])
                    }
                    return comments + [line]
                }
            }
        if !appended.isEmpty {
            let newline = lines.count > 1 && lines[0].last == cr ? [cr, lf] : [lf]
            if result.count > prefix.count && result.last != lf { result.append(contentsOf: newline) }
            for entry in appended {
                result.append(contentsOf: entry.utf8)
                result.append(contentsOf: newline)
            }
        }
        return result
    }

    private static func serialized(_ value: String) -> String {
        if value != value.trimmingCharacters(in: .whitespaces) || (value.hasPrefix("\"") && value.hasSuffix("\"")) {
            return "\"\(value)\""
        }
        return value
    }

    private struct Assignment {
        private static let whitespace = CharacterSet(charactersIn: " \t")

        let key: String
        let value: String
        let valueRange: Range<Int>

        init?(_ line: Data) {
            guard let equals = line.firstIndex(of: 0x3d) else { return nil }
            guard let rawKey = String(bytes: line[..<equals], encoding: .utf8) else { return nil }
            let key = rawKey.trimmingCharacters(in: Self.whitespace)
            guard !key.isEmpty, !key.hasPrefix("#") else { return nil }

            let start = line[(equals + 1)...].firstIndex { !Self.isWhitespace($0) && $0 != cr } ??
                (line.last == cr ? line.endIndex - 1 : line.endIndex)
            let end = line[start...].lastIndex { !Self.isWhitespace($0) && $0 != cr }.map { $0 + 1 } ?? start
            guard let value = String(bytes: line[start..<end], encoding: .utf8) else { return nil }
            switch key {
            case "scrollback-limit": self.key = "scrollback-limit-bytes"
            case "background-blur-radius": self.key = "background-blur"
            default: self.key = key
            }
            self.value = value.utf8.count >= 2 && value.hasPrefix("\"") && value.hasSuffix("\"")
                ? String(value.dropFirst().dropLast()) : value
            self.valueRange = start..<end
        }

        private static func isWhitespace(_ byte: UInt8) -> Bool {
            byte == 0x20 || byte == 0x09
        }
    }
}
