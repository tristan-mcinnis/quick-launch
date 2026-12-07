import Foundation
import Testing
@testable import QuickLaunch

/// The composer's tool commands, resolved with no model in the loop: which
/// line runs the tool at once with exactly the arguments the model's own call
/// would carry, which line is handed to the model with one tool named, which
/// is refused locally, and which is not ours at all.
@Suite("Tool command resolver")
struct ChatToolCommandResolverTests {

    /// What a deterministic line resolves to: the command's name, the tool,
    /// and the arguments JSON exactly as the toolbox will read it.
    private struct Run: Equatable {
        let command: String
        let tool: String
        let arguments: String
    }

    private struct Ground: Equatable {
        let command: String
        let tool: String
        let prompt: String
    }

    private func run(_ line: String) -> Run? {
        guard case let .run(command, tool, arguments)? = ChatToolCommandResolver.resolve(line) else { return nil }
        return Run(command: command.name, tool: tool, arguments: arguments)
    }

    private func ground(_ line: String) -> Ground? {
        guard case let .ground(command, tool, prompt)? = ChatToolCommandResolver.resolve(line) else { return nil }
        return Ground(command: command.name, tool: tool, prompt: prompt)
    }

    private func refusal(_ line: String) -> String? {
        guard case let .refused(_, message)? = ChatToolCommandResolver.resolve(line) else { return nil }
        return message
    }

    // MARK: - Reads run at once

    @Test func readCommandsRunTheToolWithTheSameArgumentsTheModelWouldSend() {
        let cases: [Run] = [
            Run(command: "plate", tool: "show_plate", arguments: #"{"refresh":false}"#),

            Run(command: "calendar", tool: "read_calendar", arguments: #"{"mode":"agenda"}"#),
            Run(command: "calendar", tool: "read_calendar", arguments: #"{"mode":"agenda"}"#),
            Run(command: "calendar", tool: "read_calendar", arguments: #"{"mode":"day","date":"2026-12-08"}"#),
            Run(command: "calendar", tool: "read_calendar", arguments: #"{"mode":"free","minutes":60}"#),
            Run(command: "calendar", tool: "read_calendar", arguments: #"{"mode":"free","minutes":15}"#),
            Run(command: "calendar", tool: "read_calendar", arguments: #"{"mode":"free","minutes":480}"#),
            Run(command: "calendar", tool: "read_calendar", arguments: #"{"mode":"search","query":"kickoff"}"#),

            Run(command: "slack", tool: "read_slack", arguments: #"{"mode":"unreads"}"#),
            Run(command: "slack", tool: "read_slack", arguments: #"{"mode":"new","since":"90m"}"#),
            Run(command: "slack", tool: "read_slack", arguments: #"{"mode":"new","since":"3h"}"#),
            Run(command: "slack", tool: "read_slack", arguments: ##"{"mode":"history","channel":"#team","limit":15}"##),
            Run(
                command: "slack",
                tool: "read_slack",
                arguments: #"{"mode":"replies","link":"https://x.slack.com/archives/C1/p1"}"#
            ),
            Run(command: "slack", tool: "read_slack", arguments: #"{"mode":"search","query":"q3 deck"}"#),

            Run(command: "mail", tool: "read_mail", arguments: #"{"mode":"inbox","limit":20}"#),
            Run(command: "mail", tool: "read_mail", arguments: #"{"mode":"inbox","limit":20,"unread":true}"#),
            Run(command: "mail", tool: "read_mail", arguments: #"{"mode":"search","query":"jade fox"}"#),
            Run(command: "mail", tool: "read_mail", arguments: #"{"mode":"search","from":"Pat"}"#),
            Run(command: "mail", tool: "read_mail", arguments: #"{"mode":"search","from":"Pat"}"#),
            Run(
                command: "mail",
                tool: "read_mail",
                arguments: #"{"mode":"show","id":"AAMkADczNDEyNjc2LTk2N2YtNDk4Mi1hY2RjLTA0NjI1MDky"}"#
            ),

            Run(command: "float", tool: "read_float", arguments: #"{"resource":"people"}"#),
            Run(command: "float", tool: "read_float", arguments: #"{"resource":"timeoffs"}"#),
            Run(command: "float", tool: "read_float", arguments: #"{"resource":"people","query":"name=Sam"}"#),

            Run(command: "memory", tool: "recall_memory", arguments: #"{"query":"jade fox"}"#),
        ]
        let lines = [
            "/plate",
            "/calendar", "/calendar agenda", "/calendar day 2026-12-08",
            "/calendar free", "/calendar free 15", "/calendar free 900", "/calendar search kickoff",
            "/slack", "/slack new", "/slack new 3h", "/slack history #team",
            "/slack replies https://x.slack.com/archives/C1/p1", "/slack search q3 deck",
            "/mail", "/mail inbox unread", "/mail search jade fox", "/mail search from Pat", "/mail from Pat",
            "/mail show AAMkADczNDEyNjc2LTk2N2YtNDk4Mi1hY2RjLTA0NjI1MDky",
            "/float", "/float timeoffs", "/float people name=Sam",
            "/memory jade fox",
        ]
        #expect(cases.count == lines.count, "one expectation per line")
        for (line, expected) in zip(lines, cases) {
            let resolved = run(line)
            #expect(resolved == expected, "\(line)")
        }
    }

    @Test func aReadCommandCarriesItsOwnDefaultsSoTheSameLineAlwaysMakesTheSameCall() {
        // The two lines that name no arguments still write the toolbox's
        // default out, rather than leaving the key off.
        #expect(run("/plate")?.arguments == #"{"refresh":false}"#)
        #expect(run("/calendar")?.arguments == #"{"mode":"agenda"}"#)
        #expect(run("/slack new")?.arguments == run("/slack new 90m")?.arguments)
        // The minutes are clamped to the range the toolbox reads.
        #expect(run("/calendar free 900")?.arguments == run("/calendar free 480")?.arguments)
        #expect(run("/calendar free 5")?.arguments == run("/calendar free 15")?.arguments)
    }

    @Test func aReadCommandKeepsTheCallersWordsInOneQuery() {
        #expect(run("/slack search q3   deck")?.arguments == #"{"mode":"search","query":"q3 deck"}"#)
        // Memory takes the rest of the line as typed, trimmed at both ends
        // and capped, so a run of spaces is not rewritten behind the user.
        #expect(run("/memory  jade   fox ")?.arguments == #"{"query":"jade   fox"}"#)
        // A Slack link reads back with its slashes as typed.
        #expect(run("/slack replies https://x.slack.com/archives/C1/p1")?.arguments.contains("https://x.slack.com") == true)
    }

    // MARK: - Proposals are grounded on the model

    @Test func proposalCommandsSendTheCleanRestOfTheLineWithOneToolNamed() {
        let cases: [Ground] = [
            Ground(command: "todo", tool: "propose_todoist_task", prompt: "buy milk"),
            Ground(command: "event", tool: "propose_event_create", prompt: "training tomorrow 10:30"),
            Ground(command: "move", tool: "propose_event_move", prompt: "run club 16:00"),
            Ground(command: "cancel", tool: "propose_event_cancel", prompt: "gym block"),
            Ground(command: "draft", tool: "propose_slack_draft", prompt: "#team shipping notes"),
        ]
        let lines = [
            "/todo buy milk",
            "/event training tomorrow 10:30",
            "/move run club 16:00",
            "/cancel gym block",
            "/draft #team shipping notes",
        ]
        #expect(cases.count == lines.count)
        for (line, expected) in zip(lines, cases) {
            #expect(ground(line) == expected, "\(line)")
        }
    }

    @Test func everyGroundedCommandNamesItsOneToolInTheTurnsDirective() {
        let cases: [(line: String, tool: String)] = [
            ("/todo buy milk", "propose_todoist_task"),
            ("/event training tomorrow 10:30", "propose_event_create"),
            ("/move run club 16:00", "propose_event_move"),
            ("/cancel gym block", "propose_event_cancel"),
            ("/draft #team shipping notes", "propose_slack_draft"),
        ]
        for item in cases {
            let resolved = ChatToolCommandResolver.resolve(item.line)
            guard case let .ground(command, tool, _)? = resolved else {
                Issue.record("\(item.line) should ground")
                continue
            }
            #expect(tool == item.tool, "\(item.line)")
            let directive = ChatToolCommandResolver.groundingDirective(for: command, tool: tool)
            #expect(directive.contains(item.tool), "\(item.line) names its tool")
            #expect(directive.contains("command"), "\(item.line) says it came from a command")
            #expect(directive.contains("/\(command.name)"), "\(item.line) names the command")
        }
    }

    // MARK: - Refusals

    @Test func aMalformedCommandIsRefusedWithAReasonAndNeverRuns() {
        let lines = [
            "/plate now",
            "/calendar tomorrow",
            "/calendar day Thursday",
            "/slack history",
            "/slack replies #team",
            "/slack new soon",
            "/mail search",
            "/mail show short",
            "/float seychelles",
            "/float people Sam",
            "/memory",
            "/todo",
            "/event",
            "/move",
            "/cancel",
            "/draft",
        ]
        for line in lines {
            let message = refusal(line)
            #expect(message?.isEmpty == false, "\(line) should be refused with a reason")
            #expect(run(line) == nil, "\(line) must never run")
            #expect(ground(line) == nil, "\(line) must never be sent")
        }
    }

    // MARK: - Not ours

    @Test func aLineThatIsNotAToolCommandIsLeftToTheComposer() {
        for line in [
            "/new", "/clear", "/plates", "/Plate", "/todoist x",
            "no slash", "/", "/etc/hosts is not updating",
        ] {
            #expect(ChatToolCommandResolver.resolve(line) == nil, "\(line) belongs to another lane")
        }
    }

    @Test func everyListedCommandResolvesToSomething() {
        for command in ChatToolCommand.all {
            let bare = ChatToolCommandResolver.resolve("/" + command.name)
            #expect(bare != nil, "/\(command.name) is listed, so it must answer")
        }
        #expect(ChatToolCommand.all.count == 11)
    }
}
