import AppKit
import Testing
@testable import Ghostty

@MainActor
struct TabShortcutHoldTests {
    @Test func waitsForSoloCommandAndHidesOnRelease() async throws {
        let hold = TabShortcutHold()
        var events: [Bool] = []
        var shownAt: ContinuousClock.Instant?
        #expect(hold.modifiersChanged(.command, eligible: { true }))
        let pressedAt = ContinuousClock.now
        hold.start(while: { true }, visibility: {
            if $0 { shownAt = .now }
            events.append($0)
        })
        #expect(events.isEmpty)
        let deadline = ContinuousClock.now + .seconds(1)
        while events.isEmpty, ContinuousClock.now < deadline {
            try await Task.sleep(for: .milliseconds(15))
        }
        #expect(events == [true])
        let displayedAt = try #require(shownAt)
        #expect(pressedAt.duration(to: displayedAt) >= .milliseconds(350))
        #expect(!hold.modifiersChanged([], eligible: { true }))
        #expect(events == [true, false])
    }

    @Test func aChordAndLossOfEligibilityDoNotRearmAnExistingPress() async throws {
        let hold = TabShortcutHold()
        var events: [Bool] = []
        #expect(hold.modifiersChanged(.command, eligible: { true }))
        hold.start(while: { true }, visibility: { events.append($0) })
        hold.cancel()
        #expect(!hold.modifiersChanged([.command, .shift], eligible: { true }))
        #expect(!hold.modifiersChanged(.command, eligible: { true }))
        try await Task.sleep(for: .milliseconds(390))
        #expect(events.isEmpty)

        hold.reset(to: .command)
        #expect(!hold.modifiersChanged(.command, eligible: { true }))
        #expect(!hold.modifiersChanged([], eligible: { true }))
        #expect(hold.modifiersChanged(.command, eligible: { true }))
        hold.start(while: { false }, visibility: { events.append($0) })
        try await Task.sleep(for: .milliseconds(390))
        #expect(events.isEmpty)
    }
}
