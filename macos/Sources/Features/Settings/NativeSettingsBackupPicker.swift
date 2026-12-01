import SwiftUI

struct NativeSettingsBackupPicker: View {
    @ObservedObject var model: NativeSettingsModel
    @Environment(\.dismiss) private var dismiss
    @State private var versions: [NativeSettingsBackups.Version] = []
    @State private var selection: NativeSettingsBackups.Version.ID?
    @State private var error: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Restore Configuration from Backup")
                .font(.title2.weight(.semibold))
                .accessibilityAddTraits(.isHeader)
            if versions.isEmpty {
                if error == nil { Text("No configuration backups yet.") }
            } else {
                Text("GhosttyCN backs up the current configuration before restoring.")
                    .foregroundStyle(.secondary)
                List(versions, selection: $selection) { version in
                    HStack {
                        Text(version.date, format: .dateTime.year().month().day().hour().minute().second())
                        Spacer()
                        if version.id == .legacy {
                            Text("Original First-Save Backup").foregroundStyle(.secondary)
                        }
                    }
                    .tag(version.id)
                }
                .frame(minHeight: 188, maxHeight: 246)
                if model.hasChanges {
                    Text("Restoring discards your unsaved settings changes.")
                        .foregroundStyle(.secondary)
                }
            }
            if let error {
                Label(error, systemImage: "exclamationmark.circle").textSelection(.enabled)
            }
            HStack {
                Spacer()
                Button("Cancel") { dismiss() }.keyboardShortcut(.cancelAction)
                Button("Restore and Reload") {
                    guard let version = versions.first(where: { $0.id == selection }) else { return }
                    do {
                        try model.restore(version)
                        dismiss()
                    } catch {
                        self.error = String(localized: "Could not restore the configuration: \(error.localizedDescription)")
                    }
                }
                .buttonStyle(.borderedProminent)
                .disabled(selection == nil)
            }
        }
        .padding(20)
        .frame(width: 480, alignment: .leading)
        .onAppear {
            do {
                versions = try model.snapshot?.backups.versions() ?? []
            } catch {
                self.error = String(localized: "Could not read the configuration backups: \(error.localizedDescription)")
            }
        }
    }
}
