import Foundation
import Testing
@testable import QuickLaunch

/// A Slack draft in the user's own Slack, through the app's own code:
/// propose it, then draft it. Opt-in, because it writes a draft:
///   QUICK_LAUNCH_LIVE_SLACK_DRAFT="#team" swift test --filter LiveSlackDraftTests
/// The value is the destination, "#channel" or "@person". Nothing here
/// sends; the draft sits in Slack for the user to clear.
@Suite("Live Slack draft", .enabled(if: ProcessInfo.processInfo.environment["QUICK_LAUNCH_LIVE_SLACK_DRAFT"] != nil))
struct LiveSlackDraftTests {
    @Test func aDraftIsProposedAndSavedInSlack() async throws {
        let to = try #require(ProcessInfo.processInfo.environment["QUICK_LAUNCH_LIVE_SLACK_DRAFT"])
        let harness = try #require(HarnessScripts.installed(), "the skills scripts are on this Mac")
        let toolbox = ChatToolbox(enabled: [.slack], harness: harness)
        let text = "Live test from Quick Launch (delete me) \(Int(Date().timeIntervalSince1970))"
        let arguments = try #require(String(
            data: JSONSerialization.data(withJSONObject: ["to": to, "text": text]),
            encoding: .utf8
        ))

        let outcome = try #require(await toolbox.run("propose_slack_draft", arguments: arguments))
        let proposal = try #require(outcome.record.slackDraft, "the draft was proposed: \(outcome.content)")
        #expect(proposal.to == to)
        #expect(proposal.text == text)

        // The user's own press, through the same call the button makes.
        try await harness.draftSlack(proposal)
    }
}
