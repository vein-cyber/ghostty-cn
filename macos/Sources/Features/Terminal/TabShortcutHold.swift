import AppKit

/// A Command hold is eligible only from its initial press. Releasing another
/// modifier or finishing a chord does not re-arm it while Command stays down.
@MainActor
final class TabShortcutHold {
    static let delay: Duration = .milliseconds(350)
    private var commandIsDown = false
    private var pending: Task<Void, Never>?
    private var hide: (() -> Void)?

    func modifiersChanged(_ flags: NSEvent.ModifierFlags, eligible: () -> Bool) -> Bool {
        let relevant = flags.intersection([.command, .control, .option, .shift, .function])
        let wasDown = commandIsDown
        commandIsDown = relevant.contains(.command)
        guard relevant == .command else {
            cancel()
            return false
        }
        return !wasDown && eligible()
    }

    func start(while eligible: @escaping () -> Bool, visibility: @escaping (Bool) -> Void) {
        cancel()
        let deadline = ContinuousClock.now + Self.delay
        pending = Task { [weak self] in
            // macOS consumes Command-Tab before it reaches our local event monitor.
            // Check eligibility while pending so the system switcher cancels the hold.
            while ContinuousClock.now < deadline {
                guard !Task.isCancelled, eligible() else { return }
                try? await Task.sleep(until: min(deadline, .now + .milliseconds(12)), clock: .continuous)
            }
            guard !Task.isCancelled, eligible(), self != nil else { return }
            self?.hide = { visibility(false) }
            visibility(true)
            while !Task.isCancelled {
                guard eligible() else {
                    self?.cancel()
                    return
                }
                try? await Task.sleep(for: .milliseconds(30))
            }
        }
    }

    func reset(to flags: NSEvent.ModifierFlags) {
        cancel()
        commandIsDown = flags.contains(.command)
    }

    func cancel() {
        pending?.cancel()
        pending = nil
        hide?()
        hide = nil
    }
}
