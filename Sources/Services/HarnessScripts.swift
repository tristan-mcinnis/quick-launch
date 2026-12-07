import Foundation

/// A task the model proposed for Todoist. Nothing is added until the user
/// presses Add to Todoist under the answer; the proposal rides on the
/// answer's tool record so a reopened chat still shows it.
struct TodoistProposal: Codable, Sendable, Equatable, Hashable {
    var id: UUID
    var content: String
    /// Todoist's own natural-language due string ("tomorrow 10am"), or empty.
    var due: String
    /// The number the user sees: 1 is p1 (highest), 4 is p4.
    var priority: Int
    var description: String

    init(id: UUID = UUID(), content: String, due: String = "", priority: Int = 4, description: String = "") {
        self.id = id
        self.content = content
        self.due = due
        self.priority = min(max(priority, 1), 4)
        self.description = description
    }

    /// "Call Sam · tomorrow · p2"
    var line: String {
        var parts = [content]
        if !due.isEmpty { parts.append(due) }
        if priority < 4 { parts.append("p\(priority)") }
        return parts.joined(separator: " · ")
    }
}

/// What a Todoist add left: the task's link.
struct TodoistAdded: Sendable, Equatable {
    var url: String
}

/// A solo work-calendar event the model proposed: a private hold with no
/// attendees, so adding it notifies nobody. Nothing is added until the user
/// presses Return or Add to Calendar under the answer; the proposal rides on
/// the answer's tool record so a reopened chat still shows it.
struct EventCreateProposal: Codable, Sendable, Equatable, Hashable {
    var id: UUID
    var subject: String
    /// `yyyy-MM-dd HH:mm`, local China time.
    var start: String
    /// Minutes.
    var duration: Int
    var body: String

    init(id: UUID = UUID(), subject: String, start: String, duration: Int = 60, body: String = "") {
        self.id = id
        self.subject = subject
        self.start = start
        self.duration = min(max(duration, 15), 480)
        self.body = body
    }

    /// "Training · 2026-12-08 10:30 · 60 min"
    var line: String {
        var parts = [subject, start]
        if duration != 60 { parts.append("\(duration) min") }
        return parts.joined(separator: " · ")
    }
}

/// What a calendar add left: the Outlook event id.
struct EventAdded: Sendable, Equatable {
    var id: String
}

/// A Slack message the model proposed: a draft in the user's own Slack and
/// nothing more. Slack keeps one draft per destination, so the user decides
/// whether to save it; the proposal rides on the answer's tool record so a
/// reopened chat still shows it.
struct SlackDraftProposal: Codable, Sendable, Equatable, Hashable {
    var id: UUID
    /// "#channel" or "@person".
    var to: String
    var text: String
    /// The parent message a reply sits under; nil is a new top-level message.
    var threadTS: String?

    init(id: UUID = UUID(), to: String, text: String, threadTS: String? = nil) {
        self.id = id
        self.to = to
        self.text = text
        self.threadTS = threadTS
    }

    /// "To #chan: the first line of the message"
    var line: String {
        let flat = text.split(separator: "\n").joined(separator: " ")
        let shown = flat.count > 60 ? String(flat.prefix(60)) + "…" : flat
        return "To \(to): \(shown)"
    }

    /// A channel, a DM, or a raw channel id, never a free-form word.
    static func isValidTo(_ s: String) -> Bool {
        s.wholeMatch(of: /[#@][A-Za-z0-9._-]{1,80}/) != nil
    }

    /// A Slack message timestamp, such as 1765000000.000100.
    static func isValidThreadTS(_ s: String) -> Bool {
        s.wholeMatch(of: /\d{10}\.\d{6}/) != nil
    }
}

/// The skills-repo scripts the chat tools call: the plate, the work
/// calendar, and the one Todoist write. A protocol seam so tests never run
/// Python, read a calendar, or write a task.
protocol HarnessScripting: Sendable {
    /// `plate.py --peek --json`: the rundown, its rows numbered.
    func plate() async throws -> PlateSnapshot
    /// The plate, read again when `fresh`, else a recent read may come back
    /// (`CachedHarness`), its `readAt` saying when.
    func plate(fresh: Bool) async throws -> PlateSnapshot
    /// `calendar-ops.py <arguments>`: read-only subcommands only.
    func calendar(_ arguments: [String]) async throws -> String
    /// `todoist-add.py`: the user's own button press, never the model's call.
    func addTodoist(_ proposal: TodoistProposal) async throws -> TodoistAdded
    /// `calendar-ops.py hold`: a solo private hold, the user's own Return or
    /// button press, never the model's call. No attendees, never `--send`.
    func addEvent(_ proposal: EventCreateProposal) async throws -> EventAdded
    /// `todoist-change.py find`: open tasks whose title holds every word.
    func findTasks(_ words: String) async throws -> [TaskMatch]
    /// `calendar-ops.py search --json`: work-calendar events by words.
    func findEvents(_ words: String) async throws -> [EventMatch]
    /// `slack-read.py <arguments>`: read-only verbs only.
    func slack(_ arguments: [String]) async throws -> String
    /// `email-ops.py <arguments>`: read-only subcommands only.
    func mail(_ arguments: [String]) async throws -> String
    /// `float-ops.py get <resource>`: an allowlisted read, nothing else.
    func float(_ arguments: [String]) async throws -> String
    /// `slack-post.py draft`: a native Slack draft, the user's own button
    /// press, never the model's call. Never `--send`.
    func draftSlack(_ proposal: SlackDraftProposal) async throws
    /// Makes one change: the user's Return (or ⌘Z for its inverse), never
    /// the model's call.
    func apply(_ change: ChangeProposal) async throws
}

extension HarnessScripting {
    func plate(fresh: Bool) async throws -> PlateSnapshot { try await plate() }
}

enum HarnessScriptError: LocalizedError, Equatable {
    case notInstalled(String)
    case failed(String)

    var errorDescription: String? {
        switch self {
        case .notInstalled(let what): "\(what) is not installed"
        case .failed(let message): message
        }
    }
}

/// Runs the scripts with Python through `ProcessRunner`: a direct argv
/// launch, no shell, every user word a single argument.
struct HarnessScripts: HarnessScripting {
    static let skillsRoot = FileManager.default.homeDirectoryForCurrentUser.appending(path: "skills", directoryHint: .isDirectory)
    static let plateScript = "plate/scripts/plate.py"
    static let todoistScript = "plate/scripts/openboard-add.py"
    static let calendarScript = "ic-calendar-ops/scripts/calendar-ops.py"
    static let changeScript = "plate/scripts/openboard-change.py"
    static let slackReadScript = "ic-slack-ops/scripts/slack-read.py"
    static let slackPostScript = "ic-slack-ops/scripts/slack-post.py"
    static let mailScript = "ic-email-ops/scripts/email-ops.py"
    static let floatScript = "ic-float/scripts/float-ops.py"
    /// The calendar subcommands that only read.
    static let calendarReads: Set<String> = ["agenda", "day", "free", "search"]
    /// The Slack verbs that only read. Nothing that posts, edits, deletes,
    /// reacts or schedules is reachable from here.
    static let slackReads: Set<String> = ["unreads", "new", "history", "replies", "search"]
    /// The work-mail verbs that only read. Never draft, send or file.
    static let mailReads: Set<String> = ["inbox", "search", "show", "thread"]
    /// The Float resources `get` may name.
    static let floatResources: Set<String> = ["people", "projects", "tasks", "timeoffs", "status"]

    /// Plate fans out to Todoist, GitHub, Slack and Outlook; about 13 s here.
    static let plateTimeout: TimeInterval = 25
    static let calendarTimeout: TimeInterval = 15
    static let todoistTimeout: TimeInterval = 20
    static let slackTimeout: TimeInterval = 20
    static let mailTimeout: TimeInterval = 20
    static let floatTimeout: TimeInterval = 15
    /// A write gets longer: Graph sometimes takes over 15 s, and a write that
    /// times out may still have landed (seen live on 2026-11-18).
    static let writeTimeout: TimeInterval = 40

    private let run: ProcessRunning
    private let python: @Sendable () -> URL?
    private let root: URL

    init(
        run: @escaping ProcessRunning = ProcessRunner.live,
        python: @escaping @Sendable () -> URL? = { ExecutableResolver.resolve("python3") },
        root: URL = HarnessScripts.skillsRoot
    ) {
        self.run = run
        self.python = python
        self.root = root
    }

    /// Every script the plate, Todoist and calendar tools call. They live in
    /// the owner's own private skills repo, not in this one.
    static let requiredScripts = [
        plateScript, todoistScript, changeScript, calendarScript,
        slackReadScript, slackPostScript, mailScript, floatScript,
    ]

    /// The harness when every script is on this Mac, else nil: on any
    /// other Mac the model is never offered a plate, Todoist or calendar
    /// tool, so it cannot even name them.
    static func installed(root: URL = HarnessScripts.skillsRoot) -> HarnessScripts? {
        let present = requiredScripts.allSatisfy {
            FileManager.default.fileExists(atPath: root.appending(path: $0).path)
        }
        return present ? HarnessScripts(root: root) : nil
    }

    func plate() async throws -> PlateSnapshot {
        let output = try await script(Self.plateScript, ["--peek", "--json"], timeout: Self.plateTimeout)
        return try PlateSnapshot(json: Data(output.utf8))
    }

    func calendar(_ arguments: [String]) async throws -> String {
        guard let verb = arguments.first, Self.calendarReads.contains(verb) else {
            throw HarnessScriptError.failed("Only calendar reads are allowed here.")
        }
        return try await script(Self.calendarScript, arguments, timeout: Self.calendarTimeout)
    }

    func slack(_ arguments: [String]) async throws -> String {
        guard let verb = arguments.first, Self.slackReads.contains(verb) else {
            throw HarnessScriptError.failed("Only Slack reads are allowed here.")
        }
        return try await script(Self.slackReadScript, arguments, timeout: Self.slackTimeout)
    }

    func mail(_ arguments: [String]) async throws -> String {
        guard let verb = arguments.first, Self.mailReads.contains(verb) else {
            throw HarnessScriptError.failed("Only work-mail reads are allowed here.")
        }
        return try await script(Self.mailScript, arguments, timeout: Self.mailTimeout)
    }

    func float(_ arguments: [String]) async throws -> String {
        guard arguments.first == "get", arguments.count >= 2, Self.floatResources.contains(arguments[1]) else {
            throw HarnessScriptError.failed("Only Float reads are allowed here.")
        }
        return try await script(Self.floatScript, arguments, timeout: Self.floatTimeout)
    }

    func draftSlack(_ proposal: SlackDraftProposal) async throws {
        var arguments = ["draft", "--to", proposal.to, "--text", proposal.text]
        if let threadTS = proposal.threadTS { arguments += ["--thread-ts", threadTS] }
        let output: String
        do {
            output = try await script(Self.slackPostScript, arguments, timeout: Self.writeTimeout)
        } catch let error as ProcessRunnerError {
            guard case .timedOut = error else { throw error }
            throw HarnessScriptError.failed("Slack did not answer in time; check Slack for the draft before trying again.")
        }
        guard output.contains("DRAFTED") else {
            throw HarnessScriptError.failed("The Slack draft was not saved.")
        }
    }

    func addTodoist(_ proposal: TodoistProposal) async throws -> TodoistAdded {
        var arguments = ["--content", proposal.content, "--priority", String(proposal.priority)]
        if !proposal.due.isEmpty { arguments += ["--due", proposal.due] }
        if !proposal.description.isEmpty { arguments += ["--description", proposal.description] }
        let output = try await script(Self.todoistScript, arguments, timeout: Self.todoistTimeout, checkStatus: false)
        let line = output.split(separator: "\n").last.map(String.init) ?? ""
        guard let data = line.data(using: .utf8),
              let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
        else { throw HarnessScriptError.failed("OpenBoard add gave no answer") }
        if let error = object["error"] as? String { throw HarnessScriptError.failed("OpenBoard add failed: \(error)") }
        guard let url = object["url"] as? String else { throw HarnessScriptError.failed("OpenBoard add gave no task link") }
        return TodoistAdded(url: url)
    }

    func findTasks(_ words: String) async throws -> [TaskMatch] {
        let object = try await json(Self.changeScript, ["find", words], timeout: Self.todoistTimeout, what: "OpenBoard search")
        let tasks = object["tasks"] as? [[String: Any]] ?? []
        return tasks.compactMap { task in
            guard let id = task["id"] as? String, let content = task["content"] as? String else { return nil }
            return TaskMatch(id: id, content: content, dueDate: task["due_date"] as? String ?? "", recurring: task["recurring"] as? Bool ?? false)
        }
    }

    func findEvents(_ words: String) async throws -> [EventMatch] {
        let output = try await script(Self.calendarScript, ["search", words, "--back", "1", "--json"], timeout: Self.calendarTimeout)
        guard let data = output.data(using: .utf8),
              let events = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]]
        else { throw HarnessScriptError.failed("Calendar search gave no answer") }
        return events.compactMap { event in
            guard let id = event["id"] as? String,
                  let start = (event["start"] as? [String: Any])?["dateTime"] as? String,
                  event["isCancelled"] as? Bool != true
            else { return nil }
            return EventMatch(
                id: id,
                subject: (event["subject"] as? String ?? "").trimmingCharacters(in: .whitespaces),
                start: String(start.prefix(16)).replacingOccurrences(of: "T", with: " "),
                attendees: (event["attendees"] as? [Any])?.count ?? 0,
                isAllDay: event["isAllDay"] as? Bool ?? false
            )
        }
    }

    func addEvent(_ proposal: EventCreateProposal) async throws -> EventAdded {
        var arguments = ["hold", "--subject", proposal.subject, "--start", proposal.start, "--duration", String(proposal.duration), "--private"]
        if !proposal.body.isEmpty { arguments += ["--body", proposal.body] }
        let output: String
        do {
            output = try await script(Self.calendarScript, arguments, timeout: Self.writeTimeout)
        } catch let error as ProcessRunnerError {
            guard case .timedOut = error else { throw error }
            throw HarnessScriptError.failed("Outlook did not answer in time, so the event may have been added. Check Outlook before trying again.")
        }
        guard output.contains("held:") else {
            throw HarnessScriptError.failed("The event was not added to the calendar.")
        }
        let id = output.split(separator: "\n")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .first { $0.hasPrefix("id:") }
            .map { String($0.dropFirst(3).trimmingCharacters(in: .whitespaces)) } ?? ""
        return EventAdded(id: id)
    }

    func apply(_ change: ChangeProposal) async throws {
        do {
            try await write(change)
        } catch let error as ProcessRunnerError {
            guard case .timedOut = error else { throw error }
            let place = change.kind == .moveEvent || change.kind == .cancelEvent ? "Outlook" : "OpenBoard"
            throw HarnessScriptError.failed("\(place) did not answer in time, so the change may have gone through. Check \(place) before trying again.")
        }
    }

    private func write(_ change: ChangeProposal) async throws {
        switch change.kind {
        case .reschedule:
            let due: [String]
            if change.to.isEmpty {
                due = ["--due", "no date"]
            } else if change.to.wholeMatch(of: /\d{4}-\d{2}-\d{2}/) != nil {
                due = ["--due-date", change.to]
            } else if change.to.wholeMatch(of: /\d{4}-\d{2}-\d{2}T[\d:]+/) != nil {
                due = ["--due-datetime", change.to]
            } else {
                due = ["--due", change.to]
            }
            _ = try await json(Self.changeScript, ["reschedule", change.targetID] + due, timeout: Self.writeTimeout, what: "OpenBoard change")
        case .complete, .reopen:
            _ = try await json(Self.changeScript, [change.kind.rawValue, change.targetID], timeout: Self.writeTimeout, what: "OpenBoard change")
        case .moveEvent:
            // Never `--send`: an event with attendees only prints a dry run,
            // which is a refusal here, not a move.
            let output = try await script(Self.calendarScript, ["move", change.targetID, "--start", change.to, "--json"], timeout: Self.writeTimeout)
            guard output.contains("moved:"), !output.contains("dry_run") else {
                throw HarnessScriptError.failed("The event was not moved; one with attendees moves only in Outlook.")
            }
        case .cancelEvent:
            // The ONLY place `--send` is ever passed, and only the user's
            // Return reaches it: the model's call can propose a cancel but
            // never run one. A solo event notifies nobody; the in-app press
            // is the user's word for that exact event. There is no undo.
            let output = try await script(Self.calendarScript, ["cancel", change.targetID, "--send", "--json"], timeout: Self.writeTimeout)
            let object = (try? JSONSerialization.jsonObject(with: Data(output.utf8))) as? [String: Any] ?? [:]
            guard object["dry_run"] as? Bool != true, object["calls"] != nil else {
                throw HarnessScriptError.failed("The event was not cancelled; cancel it in Outlook.")
            }
        }
    }

    /// Runs a script that prints one JSON object, and turns its `error` into a throw.
    private func json(_ relativePath: String, _ arguments: [String], timeout: TimeInterval, what: String) async throws -> [String: Any] {
        let output = try await script(relativePath, arguments, timeout: timeout, checkStatus: false)
        let line = output.split(separator: "\n").last.map(String.init) ?? ""
        guard let data = line.data(using: .utf8),
              let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
        else { throw HarnessScriptError.failed("\(what) gave no answer") }
        if let error = object["error"] as? String { throw HarnessScriptError.failed("\(what) failed: \(error)") }
        return object
    }

    private func script(
        _ relativePath: String,
        _ arguments: [String],
        timeout: TimeInterval,
        checkStatus: Bool = true
    ) async throws -> String {
        let scriptURL = root.appending(path: relativePath)
        guard FileManager.default.fileExists(atPath: scriptURL.path) else {
            throw HarnessScriptError.notInstalled(relativePath)
        }
        guard let python = python() else { throw HarnessScriptError.notInstalled("python3") }
        let result = try await run(python, [scriptURL.path] + arguments, timeout)
        if checkStatus, result.status != 0 {
            throw HarnessScriptError.failed(Self.lastLine(result.stderrText) ?? "\(relativePath) exited with status \(result.status)")
        }
        return result.stdoutText
    }

    /// The last line of stderr that is not a Python warning.
    private static func lastLine(_ text: String) -> String? {
        text.split(separator: "\n")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty && !$0.contains("Warning") && !$0.hasPrefix("warnings.warn") }
            .last
    }
}

/// Whether a URL the model chose may be fetched: http(s) to a public host.
/// A page or a prompt could ask the model to read `localhost` or a router;
/// those are refused.
enum PublicURLCheck {
    static func isAllowed(_ url: URL) -> Bool {
        guard let scheme = url.scheme?.lowercased(), scheme == "http" || scheme == "https",
              let host = url.host()?.lowercased(), !host.isEmpty
        else { return false }
        if host == "localhost" || host.hasSuffix(".localhost") || host.hasSuffix(".local")
            || host.hasSuffix(".internal") || !host.contains(".") {
            return false
        }
        // Any IPv6 literal, and private, loopback and link-local IPv4.
        if host.contains(":") || host.hasPrefix("[") { return false }
        let parts = host.split(separator: ".").compactMap { Int($0) }
        if parts.count == 4 {
            switch (parts[0], parts[1]) {
            case (10, _), (127, _), (0, _), (169, 254), (192, 168): return false
            case (172, 16...31): return false
            case (100, 64...127): return false
            default: return true
            }
        }
        return true
    }
}
