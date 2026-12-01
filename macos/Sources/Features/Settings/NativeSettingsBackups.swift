import Darwin
import Foundation

struct NativeSettingsBackups {
    struct Version: Identifiable, Equatable {
        enum ID: Hashable {
            case recent(UUID)
            case legacy
        }

        let id: ID
        let date: Date
    }

    private struct Record: Codable {
        let id: UUID
        let date: Date
        let contents: Data
    }

    private static let limit = 7
    private let directory: URL
    private let legacy: URL

    private var history: URL { directory.appendingPathComponent("history.json") }

    init(for target: URL) {
        directory = target.appendingPathExtension("ghostty-cn-backups")
        legacy = target.appendingPathExtension("before-ghostty-cn-native")
    }

    func versions() throws -> [Version] {
        var result = try records(from: readHistory()).map { Version(id: .recent($0.id), date: $0.date) }
        if let attributes = try attributes(at: legacy), attributes[.type] as? FileAttributeType == .typeRegular {
            result.append(Version(id: .legacy, date: attributes[.modificationDate] as? Date ?? .distantPast))
        }
        return result
    }

    func contents(of version: Version) throws -> Data {
        switch version.id {
        case .recent(let id):
            if let record = try records(from: readHistory()).first(where: { $0.id == id }) {
                return record.contents
            }
        case .legacy:
            if try attributes(at: legacy)?[.type] as? FileAttributeType == .typeRegular {
                return try Data(contentsOf: legacy)
            }
        }
        throw NativeSettingsConfig.EditError.backupUnavailable
    }

    func record(_ contents: Data, applying change: () throws -> Void) throws {
        let manager = FileManager.default
        try manager.createDirectory(at: directory, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        guard try attributes(at: directory)?[.type] as? FileAttributeType == .typeDirectory else {
            throw NativeSettingsConfig.EditError.backupUnavailable
        }

        let lock = directory.appendingPathComponent("lock")
        let descriptor = open(lock.path, O_CREAT | O_RDWR | O_CLOEXEC | O_NOFOLLOW, mode_t(0o600))
        guard descriptor >= 0 else { throw POSIXError(POSIXErrorCode(rawValue: errno) ?? .EIO) }
        defer { close(descriptor) }
        guard flock(descriptor, LOCK_EX | LOCK_NB) == 0 else {
            if errno == EWOULDBLOCK { throw NativeSettingsConfig.EditError.changedOnDisk }
            throw POSIXError(POSIXErrorCode(rawValue: errno) ?? .EIO)
        }
        // Release the lock even if a child process inherited the descriptor before exec.
        defer { _ = flock(descriptor, LOCK_UN) }

        let previous = try readHistory()
        let kept = try records(from: previous).prefix(Self.limit - 1)
        let next = [Record(id: UUID(), date: .now, contents: contents)] + kept
        try JSONEncoder().encode(next).write(to: history, options: .atomic)
        do {
            try change()
        } catch {
            // A rejected write must leave the last seven successful snapshots available.
            if let previous {
                try previous.write(to: history, options: .atomic)
            } else {
                try manager.removeItem(at: history)
            }
            throw error
        }
    }

    private func readHistory() throws -> Data? {
        guard let attributes = try attributes(at: history) else { return nil }
        guard attributes[.type] as? FileAttributeType == .typeRegular else {
            throw NativeSettingsConfig.EditError.backupUnavailable
        }
        return try Data(contentsOf: history)
    }

    private func records(from data: Data?) throws -> [Record] {
        guard let data else { return [] }
        return try JSONDecoder().decode([Record].self, from: data)
    }

    private func attributes(at url: URL) throws -> [FileAttributeKey: Any]? {
        do {
            return try FileManager.default.attributesOfItem(atPath: url.path)
        } catch let error as NSError where error.domain == NSCocoaErrorDomain &&
                (error.code == NSFileNoSuchFileError || error.code == NSFileReadNoSuchFileError) {
            return nil
        }
    }
}
