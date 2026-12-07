import Foundation
import Testing
@testable import QuickLaunch

/// The event cancel on the real work calendar, through the app's own code:
/// find the throwaway hold by its words, propose the cancel, apply it, and
/// read back that it is gone. Opt-in, because it DELETES the event:
///   QUICK_LAUNCH_LIVE_CALENDAR_CANCEL="<throwaway hold subject>" \
///     swift test --filter LiveCalendarCancelTests
/// Make a solo hold first; this test deletes it. Nothing else is touched.
@Suite("Live calendar cancel", .enabled(if: ProcessInfo.processInfo.environment["QUICK_LAUNCH_LIVE_CALENDAR_CANCEL"] != nil))
struct LiveCalendarCancelTests {
    @Test func aSoloHoldIsProposedCancelledAndGone() async throws {
        let subject = try #require(ProcessInfo.processInfo.environment["QUICK_LAUNCH_LIVE_CALENDAR_CANCEL"])
        let harness = try #require(HarnessScripts.installed(), "the skills scripts are on this Mac")
        let toolbox = ChatToolbox(enabled: [.calendar], harness: harness)

        let before = try await harness.findEvents(subject)
        try #require(!before.isEmpty, "no event named \"\(subject)\" was found to cancel")

        let outcome = try #require(await toolbox.run(
            "propose_event_cancel",
            arguments: "{\"event\":\"\(subject)\"}"
        ))
        let change = try #require(outcome.record.change, "one solo event matched: \(outcome.content)")
        #expect(change.kind == .cancelEvent)
        #expect(change.line.hasPrefix(subject))

        try await harness.apply(change)

        let after = try await harness.findEvents(subject)
        #expect(!after.contains { $0.id == change.targetID }, "the event is gone: \(after)")
    }
}
