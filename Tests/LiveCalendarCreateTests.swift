import Foundation
import Testing
@testable import QuickLaunch

/// Event creation on the real work calendar, through the app's own code:
/// propose the event, add it, and read it back. Opt-in, because it writes:
///   QUICK_LAUNCH_LIVE_CALENDAR_CREATE="<subject>|<yyyy-MM-dd HH:mm>" \
///     swift test --filter LiveCalendarCreateTests
/// Nothing here deletes the event; remove it in Outlook afterwards.
@Suite("Live calendar create", .enabled(if: ProcessInfo.processInfo.environment["QUICK_LAUNCH_LIVE_CALENDAR_CREATE"] != nil))
struct LiveCalendarCreateTests {
    @Test func aSoloEventIsProposedAddedAndReadBack() async throws {
        let spec = try #require(ProcessInfo.processInfo.environment["QUICK_LAUNCH_LIVE_CALENDAR_CREATE"])
        let parts = spec.split(separator: "|", maxSplits: 1).map(String.init)
        try #require(parts.count == 2)
        let (subject, start) = (parts[0], parts[1])
        let harness = try #require(HarnessScripts.installed(), "the skills scripts are on this Mac")
        let toolbox = ChatToolbox(enabled: [.calendar], harness: harness)

        let outcome = try #require(await toolbox.run(
            "propose_event_create",
            arguments: "{\"subject\":\"\(subject)\",\"start\":\"\(start)\"}"
        ))
        let proposal = try #require(outcome.record.event, "the event was proposed: \(outcome.content)")
        #expect(proposal.start == start)

        _ = try await harness.addEvent(proposal)

        let after = try await harness.findEvents(subject)
        #expect(after.contains { $0.subject == subject && $0.start == start }, "read back at \(start): \(after)")
    }
}
