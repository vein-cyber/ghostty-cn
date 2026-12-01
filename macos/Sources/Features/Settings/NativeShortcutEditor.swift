import AppKit
import SwiftUI

struct NativeShortcutEditor: View {
    struct Target: Identifiable {
        let id = UUID()
        let binding: NativeSettingsModel.ActiveShortcut?
    }

    let target: Target
    @ObservedObject var model: NativeSettingsModel
    @Environment(\.dismiss) private var dismiss
    @State private var trigger: String
    @State private var actions: [String]
    @State private var error: String?
    @State private var eventMonitor: Any?

    init(target: Target, model: NativeSettingsModel) {
        self.target = target
        self.model = model
        _trigger = State(initialValue: target.binding?.trigger ?? "")
        let previousActions = target.binding?.actions ?? []
        _actions = State(initialValue: previousActions.isEmpty || previousActions == ["unbind"] ? [""] : previousActions)
    }

    private var theme: NativeSettingsAppearance { model.appearance }
    private var suggestions: [(action: String, title: String)] {
        Set(model.activeShortcuts.flatMap(\.actions))
            .map { (action: $0, title: NativeShortcutAction.title(for: $0)) }
            .sorted {
                let order = $0.title.localizedStandardCompare($1.title)
                return order == .orderedSame ? $0.action < $1.action : order == .orderedAscending
            }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(editorTitle)
                .font(.system(size: 18, weight: .semibold))
                .accessibilityAddTraits(.isHeader)

            VStack(alignment: .leading, spacing: 8) {
                Text("Key Combination").fontWeight(.medium)
                HStack {
                    TextField("Key Combination", text: $trigger, prompt: Text("super+shift+k"))
                        .labelsHidden()
                        .textFieldStyle(.roundedBorder)
                        .font(.system(.body, design: .monospaced))
                    Button(eventMonitor == nil ? String(localized: "Record Keys") : String(localized: "Cancel Recording")) {
                        if eventMonitor == nil { startRecording() } else { stopRecording() }
                    }
                }
                if eventMonitor != nil {
                    Text("Press the keys for this shortcut. Press Escape to cancel recording.")
                        .font(.caption)
                        .foregroundStyle(theme.secondary)
                }
            }

            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Action").fontWeight(.medium)
                    Spacer()
                    let suggestions = suggestions
                    if !suggestions.isEmpty {
                        Menu("Choose Action") {
                            ForEach(suggestions, id: \.action) { suggestion in
                                Button(suggestion.title) {
                                    if actions.isEmpty { actions.append(suggestion.action) } else { actions[0] = suggestion.action }
                                }
                            }
                        }
                        .fixedSize()
                    }
                }
                ScrollView {
                    VStack(spacing: 6) {
                        ForEach(actions.indices, id: \.self) { index in
                            HStack {
                                TextField("Ghostty Action", text: $actions[index], prompt: Text("new_tab"))
                                    .labelsHidden()
                                    .textFieldStyle(.roundedBorder)
                                    .font(.system(.body, design: .monospaced))
                                if actions.count > 1 {
                                    Button {
                                        actions.remove(at: index)
                                    } label: { Image(systemName: "minus.circle") }
                                        .buttonStyle(.borderless)
                                        .accessibilityLabel("Remove Action")
                                }
                            }
                        }
                    }
                }
                .frame(height: min(CGFloat(actions.count) * 31, 124))
                Button {
                    actions.append("")
                } label: { Label("Add Chained Action", systemImage: "plus") }
                    .buttonStyle(.borderless)
            }

            if let error {
                Label(error, systemImage: "exclamationmark.circle").font(.callout).textSelection(.enabled)
            }

            HStack {
                if let binding = target.binding, !binding.disabled {
                    Button("Disable Shortcut", role: .destructive) {
                        apply { try model.disableShortcut(binding) }
                    }
                }
                Spacer()
                Button("Cancel") { dismiss() }
                    .keyboardShortcut(.cancelAction)
                Button(target.binding?.disabled == true ? String(localized: "Enable Shortcut") : String(localized: "Apply Shortcut")) {
                    apply { try model.changeShortcut(target.binding, trigger: trigger, actions: actions) }
                }
                .buttonStyle(.borderedProminent)
                .disabled(trigger.trimmingCharacters(in: .whitespaces).isEmpty || actions.contains { $0.trimmingCharacters(in: .whitespaces).isEmpty })
            }
        }
        .padding(20)
        .frame(width: 490)
        .background(theme.background)
        .foregroundStyle(theme.foreground)
        .tint(theme.accent)
        .onDisappear(perform: stopRecording)
    }

    private var editorTitle: String {
        if target.binding?.disabled == true { return String(localized: "Enable Shortcut") }
        return target.binding == nil ? String(localized: "Add Shortcut") : String(localized: "Edit Shortcut")
    }

    private func apply(_ update: () throws -> Void) {
        stopRecording()
        do {
            try update()
            dismiss()
        } catch {
            self.error = error.localizedDescription
        }
    }

    private func startRecording() {
        eventMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            guard event.window?.sheetParent != nil else { return event }
            if event.keyCode == 53 && event.modifierFlags.isDisjoint(with: [.command, .control, .option, .shift]) {
                stopRecording()
                return nil
            }
            if let keys = Self.recordedKeys(event) {
                trigger = Self.scopePrefix(trigger) + keys
                stopRecording()
            }
            return nil
        }
    }

    private func stopRecording() {
        if let eventMonitor {
            NSEvent.removeMonitor(eventMonitor)
            self.eventMonitor = nil
        }
    }

    static func recordedKeys(_ event: NSEvent) -> String? {
        let mods: [(NSEvent.ModifierFlags, String)] = [(.control, "ctrl"), (.option, "alt"), (.shift, "shift"), (.command, "super")]
        let key: String
        if let text = event.characters(byApplyingModifiers: []), text.unicodeScalars.count == 1,
           let scalar = text.unicodeScalars.first, !CharacterSet.controlCharacters.contains(scalar),
           !(0xf700...0xf8ff).contains(scalar.value), ![" ", ">"].contains(text) {
            key = text
        } else if let physical = Ghostty.Input.Key(keyCode: event.keyCode) {
            key = physical.rawValue.replacingOccurrences(of: "([a-z])([A-Z])", with: "$1_$2", options: .regularExpression)
                .replacingOccurrences(of: "^(digit|numpad)([0-9])$", with: "$1_$2", options: .regularExpression)
                .lowercased()
        } else {
            return nil
        }
        return (mods.filter { event.modifierFlags.contains($0.0) }.map(\.1) + [key]).joined(separator: "+")
    }

    private static func scopePrefix(_ trigger: String) -> String {
        var rest = trigger[...]
        if let slash = rest.firstIndex(of: "/"), slash != rest.startIndex,
           !rest[..<slash].contains(where: { $0 == "+" || $0 == ">" }) {
            rest = rest[rest.index(after: slash)...]
        }
        let flags = ["global:", "all:", "unconsumed:", "performable:"]
        while let flag = flags.first(where: { rest.hasPrefix($0) }) { rest = rest.dropFirst(flag.count) }
        return String(trigger.dropLast(rest.count))
    }
}
