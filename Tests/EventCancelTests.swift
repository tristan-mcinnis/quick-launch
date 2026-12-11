import Foundation
import Testing
@testable import QuickLaunch

/// `propose_event_cancel`: the model names an event, the toolbox finds
/// exactly one upcoming solo event, and only the user's Return deletes it.
/// The write path is the one place `--send` is ever passed, for that exact
/// event only.
@Suite("Event cancel")
struct EventCancelTests {
    /// Upcoming dates relative to today, so the fixtures never fall into the
    /// past (fixed December 2026 dates broke CI once those days had gone).
    static func day(_ offset: Int) -> String {
        let date = Calendar.current.date(byAdding: .day, value: offset, to: Date())!
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = .current
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: date)
    }

    @Test func aSoloEventIsProposedAndNothingIsDeleted() async throws {
        let harness = FakeHarness()
        await harness.setEvents([
            EventMatch(id: "e1", subject: "Chat test hold", start: "\(Self.day(1)) 09:00", attendees: 0, isAllDay: false),
            EventMatch(id: "e2", subject: "Naming workshop", start: "\(Self.day(2)) 12:00", attendees: 16, isAllDay: false),
        ])
        let toolbox = ChatToolbox(enabled: [.calendar], harness: harness)
        let outcome = try #require(await toolbox.run(
            "propose_event_cancel",
            arguments: #"{"event":"chat test hold","on_date":"\#(Self.day(1))"}"#
        ))
        #expect(outcome.status == .succeeded)
        let change = try #require(outcome.record.change)
        #expect(change.kind == .cancelEvent)
        #expect(change.targetID == "e1")
        #expect(change.actionLabel == "Cancel Event")
        #expect(change.line == "Chat test hold · \(Self.day(1)) 09:00")
        #expect(change.doneLine == "Cancelled: Chat test hold")
        #expect(outcome.record.kind == .changeProposal)
        #expect(outcome.content.contains("not cancelled"))
        #expect(await harness.applied.isEmpty, "the model cannot delete an event")
    }

    @Test func anEventWithAttendeesIsRefusedBecauseCancellingEmailsThem() async throws {
        let harness = FakeHarness()
        await harness.setEvents([EventMatch(id: "e1", subject: "Run club", start: "\(Self.day(2)) 07:30", attendees: 3, isAllDay: false)])
        let toolbox = ChatToolbox(enabled: [.calendar], harness: harness)
        let outcome = try #require(await toolbox.run("propose_event_cancel", arguments: #"{"event":"run club"}"#))
        #expect(outcome.status == .refused)
        #expect(outcome.content.contains("Outlook"))
    }

    @Test func severalMatchesProposeNothingAndPastEventsAreSkipped() async throws {
        let harness = FakeHarness()
        await harness.setEvents([
            EventMatch(id: "e1", subject: "Run club", start: "\(Self.day(2)) 07:30", attendees: 0, isAllDay: false),
            EventMatch(id: "e2", subject: "Run club", start: "\(Self.day(3)) 07:30", attendees: 0, isAllDay: false),
            EventMatch(id: "e3", subject: "Run club", start: "2020-01-01 07:30", attendees: 0, isAllDay: false),
        ])
        let toolbox = ChatToolbox(enabled: [.calendar], harness: harness)
        let several = try #require(await toolbox.run("propose_event_cancel", arguments: #"{"event":"run club"}"#))
        #expect(several.status == .succeeded)
        #expect(several.content.contains("Several events match"))
        let onDate = try #require(await toolbox.run("propose_event_cancel", arguments: #"{"event":"run club","on_date":"\#(Self.day(2))"}"#))
        #expect(onDate.record.change?.targetID == "e1")
        let empty = FakeHarness()
        let noMatches = ChatToolbox(enabled: [.calendar], harness: empty)
        let none = try #require(await noMatches.run("propose_event_cancel", arguments: #"{"event":"missing thing"}"#))
        #expect(none.status == .refused)
    }

    @Test func theWritePathPassesSendForTheExactSoloEventOnly() async throws {
        let runs = RunLog()
        let scripts = HarnessScripts(
            run: runs.runner(stdout: #"{"calls":[{"method":"DELETE","path":"/me/events/e1","id":"e1"}]}"#),
            python: { URL(fileURLWithPath: "/usr/bin/true") },
            root: HarnessToolsTests.skillsStub()
        )
        let change = ChangeProposal(kind: .cancelEvent, targetID: "e1", title: "Chat test hold", from: "2026-12-08 09:00")
        try await scripts.apply(change)
        let call = try #require(await runs.calls.first)
        #expect(call.dropFirst() == ["cancel", "e1", "--send", "--json"])
    }

    @Test func aDryRunOrATimeoutIsNotADelete() async {
        let dry = HarnessScripts(
            run: RunLog().runner(stdout: #"{"dry_run": true, "summary": "cancel 'x'", "why": "Deleting is not reversible, so it needs Tristan's word."}"#),
            python: { URL(fileURLWithPath: "/usr/bin/true") },
            root: HarnessToolsTests.skillsStub()
        )
        await #expect(throws: HarnessScriptError.failed("The event was not cancelled; cancel it in Outlook.")) {
            try await dry.apply(ChangeProposal(kind: .cancelEvent, targetID: "e1", title: "x", from: "2026-12-08 09:00"))
        }
        let timedOut = HarnessScripts(
            run: { _, _, seconds in throw ProcessRunnerError.timedOut(executable: "python3", seconds: seconds) },
            python: { URL(fileURLWithPath: "/usr/bin/true") },
            root: HarnessToolsTests.skillsStub()
        )
        await #expect(throws: HarnessScriptError.failed("Outlook did not answer in time, so the change may have gone through. Check Outlook before trying again.")) {
            try await timedOut.apply(ChangeProposal(kind: .cancelEvent, targetID: "e1", title: "x", from: "2026-12-08 09:00"))
        }
    }
}
