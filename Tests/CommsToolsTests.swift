import Foundation
import Testing
@testable import QuickLaunch

/// The Slack, work-mail and Float scripts, and the one Slack write: a draft
/// in the user's own Slack, never a send.
@Suite("Comms tools")
struct CommsToolsTests {

    private static func scripts(stdout: String, runs: RunLog? = nil) -> HarnessScripts {
        HarnessScripts(
            run: (runs ?? RunLog()).runner(stdout: stdout),
            python: { URL(fileURLWithPath: "/usr/bin/true") },
            root: HarnessToolsTests.skillsStub()
        )
    }

    // MARK: - HarnessScripts

    @Test func aSlackReadPassesThroughTheWhitelistedVerb() async throws {
        let runs = RunLog()
        let root = HarnessToolsTests.skillsStub()
        let scripts = HarnessScripts(
            run: runs.runner(stdout: "unreads text"),
            python: { URL(fileURLWithPath: "/usr/bin/true") },
            root: root
        )
        let text = try await scripts.slack(["unreads", "--limit", "5", "--json"])
        #expect(text == "unreads text")
        let script = root.appending(path: HarnessScripts.slackReadScript).path
        #expect(await runs.calls == [[script, "unreads", "--limit", "5", "--json"]])

        // A write and an unknown verb are refused before the script runs.
        await #expect(throws: HarnessScriptError.failed("Only Slack reads are allowed here.")) {
            try await scripts.slack(["send", "--to", "x"])
        }
        await #expect(throws: HarnessScriptError.self) { try await scripts.slack(["files", "--json"]) }
        #expect(await runs.calls.count == 1, "nothing ran for the refused verbs")
    }

    @Test func aMailReadPassesThroughAndWritesAreRefused() async throws {
        let runs = RunLog()
        let root = HarnessToolsTests.skillsStub()
        let scripts = HarnessScripts(
            run: runs.runner(stdout: "inbox text"),
            python: { URL(fileURLWithPath: "/usr/bin/true") },
            root: root
        )
        let text = try await scripts.mail(["inbox", "--limit", "5"])
        #expect(text == "inbox text")
        let script = root.appending(path: HarnessScripts.mailScript).path
        #expect(await runs.calls == [[script, "inbox", "--limit", "5"]])

        await #expect(throws: HarnessScriptError.failed("Only work-mail reads are allowed here.")) {
            try await scripts.mail(["draft", "--to", "a@b.c"])
        }
        await #expect(throws: HarnessScriptError.self) { try await scripts.mail(["send", "x"]) }
        #expect(await runs.calls.count == 1, "nothing ran for the refused verbs")
    }

    @Test func aFloatReadPassesThroughAndWritesAreRefused() async throws {
        let runs = RunLog()
        let root = HarnessToolsTests.skillsStub()
        let scripts = HarnessScripts(
            run: runs.runner(stdout: "people text"),
            python: { URL(fileURLWithPath: "/usr/bin/true") },
            root: root
        )
        let text = try await scripts.float(["get", "people"])
        #expect(text == "people text")
        let script = root.appending(path: HarnessScripts.floatScript).path
        #expect(await runs.calls == [[script, "get", "people"]])

        await #expect(throws: HarnessScriptError.failed("Only Float reads are allowed here.")) {
            try await scripts.float(["write", "people", "Sam"])
        }
        await #expect(throws: HarnessScriptError.self) { try await scripts.float(["get", "secrets"]) }
        #expect(await runs.calls.count == 1, "nothing ran for the refused resources")
    }

    @Test func draftSlackPassesEachFieldAsOneArgumentAndNeverSends() async throws {
        let runs = RunLog()
        let root = HarnessToolsTests.skillsStub()
        let scripts = HarnessScripts(
            run: runs.runner(stdout: "DRAFTED id=123\nSitting in Slack, press send when ready"),
            python: { URL(fileURLWithPath: "/usr/bin/true") },
            root: root
        )
        try await scripts.draftSlack(SlackDraftProposal(
            to: "#team",
            text: "hello; --send",
            threadTS: "1765000000.000100"
        ))
        let script = root.appending(path: HarnessScripts.slackPostScript).path
        let call = try #require(await runs.calls.first)
        #expect(call == [
            script, "draft", "--to", "#team", "--text", "hello; --send",
            "--thread-ts", "1765000000.000100",
        ])
        #expect(!call.contains("--send"), "a draft is never a send")
    }

    @Test func aDraftSlackWithoutTheDraftedMarkerThrows() async {
        let scripts = Self.scripts(stdout: "error: token")
        await #expect(throws: HarnessScriptError.failed("The Slack draft was not saved.")) {
            try await scripts.draftSlack(SlackDraftProposal(to: "#team", text: "hello"))
        }
    }

    @Test func aDraftSlackTimeoutSaysCheckSlack() async {
        let scripts = HarnessScripts(
            run: { _, _, seconds in throw ProcessRunnerError.timedOut(executable: "python3", seconds: seconds) },
            python: { URL(fileURLWithPath: "/usr/bin/true") },
            root: HarnessToolsTests.skillsStub()
        )
        await #expect(throws: HarnessScriptError.failed("Slack did not answer in time; check Slack for the draft before trying again.")) {
            try await scripts.draftSlack(SlackDraftProposal(to: "#team", text: "hello"))
        }
    }

    @Test func withoutTheSlackOrMailScriptsThereIsNoHarness() throws {
        let root = FileManager.default.temporaryDirectory.appending(path: "skills-partial-\(UUID().uuidString)")
        for path in HarnessScripts.requiredScripts where path != HarnessScripts.slackPostScript {
            let url = root.appending(path: path)
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try Data().write(to: url)
        }
        #expect(HarnessScripts.installed(root: root) == nil, "one missing script and the model is offered nothing")
    }

    // MARK: - read_slack

    @Test func readSlackMapsEachModeToArguments() async throws {
        let harness = FakeHarness()
        let toolbox = ChatToolbox(enabled: [.slack], harness: harness)

        func run(_ arguments: String) async -> ChatToolOutcome? {
            await toolbox.run("read_slack", arguments: arguments)
        }

        let unreads = try #require(await run("{}"))
        #expect(unreads.status == .succeeded)
        #expect(unreads.record.kind == .slack)
        #expect(unreads.record.summary == "Read Slack: unreads")
        #expect(unreads.content.contains("Slack read"))
        let fresh = try #require(await run(#"{"mode":"new","since":"90m"}"#))
        #expect(fresh.status == .succeeded)
        let history = try #require(await run(##"{"mode":"history","channel":"#a,#b","limit":20}"##))
        #expect(history.status == .succeeded)
        let link = try #require(await run(#"{"mode":"replies","link":"https://x.slack.com/archives/C1/p1"}"#))
        #expect(link.status == .succeeded)
        let thread = try #require(await run(##"{"mode":"replies","channel":"#a","thread_ts":"1765000000.000100"}"##))
        #expect(thread.status == .succeeded)
        let search = try #require(await run(#"{"mode":"search","query":"words"}"#))
        #expect(search.status == .succeeded)

        #expect(await harness.slackCalls == [
            ["unreads", "--limit", "15", "--json"],
            ["new", "--since", "90m", "--json"],
            ["history", "--channel", "#a,#b", "--limit", "20", "--json"],
            ["replies", "https://x.slack.com/archives/C1/p1", "--json"],
            ["replies", "--channel", "#a", "--thread-ts", "1765000000.000100", "--json"],
            ["search", "--query", "words", "--json"],
        ])

        // A limit is clamped, never passed wild.
        let clamped = try #require(await run(#"{"limit":999}"#))
        #expect(clamped.status == .succeeded)
        #expect(await harness.slackCalls.last == ["unreads", "--limit", "50", "--json"])
    }

    @Test func readSlackRefusesWhatItCannotMap() async throws {
        let harness = FakeHarness()
        let toolbox = ChatToolbox(enabled: [.slack], harness: harness)
        #expect(await toolbox.run("read_slack", arguments: #"{"mode":"history"}"#)?.status == .refused)
        #expect(await toolbox.run("read_slack", arguments: #"{"mode":"search"}"#)?.status == .refused)
        #expect(await toolbox.run("read_slack", arguments: #"{"mode":"new","since":"yesterday"}"#)?.status == .refused)
        #expect(await toolbox.run("read_slack", arguments: ##"{"mode":"replies","channel":"#a"}"##)?.status == .refused)
        #expect(await toolbox.run("read_slack", arguments: #"{"mode":"dms"}"#)?.status == .refused)
        #expect(await harness.slackCalls.isEmpty, "a refusal runs nothing")
    }

    @Test func aSlackReadThatFailsAnswersTheModel() async throws {
        let harness = FakeHarness()
        await harness.setSlackError(HarnessScriptError.failed("Slack answered 401"))
        let toolbox = ChatToolbox(enabled: [.slack], harness: harness)
        let outcome = try #require(await toolbox.run("read_slack", arguments: "{}"))
        #expect(outcome.status == .failed)
        #expect(outcome.record.failed == true)
        #expect(outcome.content.contains("Slack answered 401"))
    }

    // MARK: - propose_slack_draft

    @Test func proposingASlackDraftChecksEachFieldAndWritesNothing() async throws {
        let harness = FakeHarness()
        let toolbox = ChatToolbox(enabled: [.slack], harness: harness)

        let good = try #require(await toolbox.run(
            "propose_slack_draft",
            arguments: ##"{"to":"#team","text":"hello"}"##
        ))
        #expect(good.status == .succeeded)
        #expect(good.record.kind == .slackDraftProposal)
        #expect(!good.record.drawsAboveAnswer)
        #expect(good.content.contains("not drafted"))
        let proposal = try #require(good.record.slackDraft)
        #expect(proposal.to == "#team")
        #expect(proposal.text == "hello")
        #expect(proposal.threadTS == nil)
        #expect(proposal.line == "To #team: hello")
        #expect(await harness.slackDrafts.isEmpty, "the model cannot draft")

        // A missing destination, a bare word, no text, too much text and a
        // malformed parent ts are all refused.
        let refusals = [
            #"{"text":"hello"}"#,
            #"{"to":"team","text":"hello"}"#,
            ##"{"to":"#team","text":""}"##,
            ##"{"to":"#team","text":"\##(String(repeating: "x", count: 2001))"}"##,
            ##"{"to":"#team","text":"hello","thread_ts":"1765000000.0001"}"##,
        ]
        for arguments in refusals {
            let outcome = try #require(await toolbox.run("propose_slack_draft", arguments: arguments))
            #expect(outcome.status == .refused, "\(arguments)")
            #expect(outcome.record.kind == .slackDraftProposal)
            #expect(outcome.record.slackDraft == nil)
        }
        #expect(await harness.slackDrafts.isEmpty)

        // A reply carries its parent ts.
        let reply = try #require(await toolbox.run(
            "propose_slack_draft",
            arguments: #"{"to":"@sam","text":"a reply","thread_ts":"1765000000.000100"}"#
        ))
        #expect(reply.status == .succeeded)
        #expect(reply.record.slackDraft?.threadTS == "1765000000.000100")
        #expect(reply.record.slackDraft?.line == "To @sam: a reply")
    }

    // MARK: - read_mail

    @Test func readMailMapsInboxSearchShowThread() async throws {
        let harness = FakeHarness()
        let toolbox = ChatToolbox(enabled: [.mail], harness: harness)

        let inbox = try #require(await toolbox.run(
            "read_mail",
            arguments: #"{"mode":"inbox","limit":5,"unread":true,"folder":"Junk Email"}"#
        ))
        #expect(inbox.status == .succeeded)
        #expect(inbox.record.kind == .mail)
        #expect(inbox.record.summary == "Read work mail: inbox")
        #expect(inbox.content.contains("Mail read"))

        let from = try #require(await toolbox.run("read_mail", arguments: #"{"mode":"search","from":"sam@acme.com"}"#))
        #expect(from.status == .succeeded)
        let words = try #require(await toolbox.run(
            "read_mail",
            arguments: #"{"mode":"search","query":"pricing","days":999}"#
        ))
        #expect(words.status == .succeeded)
        let id = String(repeating: "A", count: 40)
        let show = try #require(await toolbox.run("read_mail", arguments: ##"{"mode":"show","id":"\##(id)"}"##))
        #expect(show.status == .succeeded)
        let thread = try #require(await toolbox.run("read_mail", arguments: ##"{"mode":"thread","id":"\##(id)"}"##))
        #expect(thread.status == .succeeded)

        #expect(await harness.mailCalls == [
            ["inbox", "--limit", "5", "--unread", "--folder", "Junk Email"],
            ["search", "--from", "sam@acme.com"],
            ["search", "pricing", "--days", "90"],
            ["show", id],
            ["thread", id],
        ])

        // An id too short to be a message, and a search with nothing to find.
        #expect(await toolbox.run("read_mail", arguments: #"{"mode":"show","id":"abc"}"#)?.status == .refused)
        #expect(await toolbox.run("read_mail", arguments: #"{"mode":"search"}"#)?.status == .refused)
        #expect(await toolbox.run("read_mail", arguments: #"{"mode":"folder"}"#)?.status == .refused)
        #expect(await harness.mailCalls.count == 5, "a refusal runs nothing")
    }

    @Test func aMailReadThatFailsAnswersTheModel() async throws {
        let harness = FakeHarness()
        await harness.setMailError(HarnessScriptError.failed("Graph answered 401"))
        let toolbox = ChatToolbox(enabled: [.mail], harness: harness)
        let outcome = try #require(await toolbox.run("read_mail", arguments: "{}"))
        #expect(outcome.status == .failed)
        #expect(outcome.content.contains("Graph answered 401"))
    }

    // MARK: - read_float

    @Test func readFloatRefusesUnknownResourcesAndBadQueries() async throws {
        let harness = FakeHarness()
        let toolbox = ChatToolbox(enabled: [.float], harness: harness)

        let people = try #require(await toolbox.run("read_float", arguments: #"{"resource":"people"}"#))
        #expect(people.status == .succeeded)
        #expect(people.record.kind == .float)
        #expect(people.record.summary == "Read Float: people")
        #expect(people.content.contains("Float read"))
        let filtered = try #require(await toolbox.run(
            "read_float",
            arguments: #"{"resource":"people","query":"name=Sam"}"#
        ))
        #expect(filtered.status == .succeeded)

        #expect(await harness.floatCalls == [["get", "people"], ["get", "people", "--query", "name=Sam"]])

        #expect(await toolbox.run("read_float", arguments: #"{"resource":"secrets"}"#)?.status == .refused)
        #expect(await toolbox.run("read_float", arguments: #"{"resource":"people","query":"Sam"}"#)?.status == .refused)
        #expect(await toolbox.run("read_float", arguments: "{}")?.status == .refused)
        #expect(await harness.floatCalls.count == 2, "a refusal runs nothing")
    }

    @Test func aFloatReadThatFailsAnswersTheModel() async throws {
        let harness = FakeHarness()
        await harness.setFloatError(HarnessScriptError.failed("Float answered 401"))
        let toolbox = ChatToolbox(enabled: [.float], harness: harness)
        let outcome = try #require(await toolbox.run("read_float", arguments: #"{"resource":"people"}"#))
        #expect(outcome.status == .failed)
        #expect(outcome.content.contains("Float answered 401"))
    }
}
