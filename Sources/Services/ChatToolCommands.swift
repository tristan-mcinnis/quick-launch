import Foundation

/// One composer command over a chat tool: deterministic forms run the tool
/// at once, grounded forms hand the rest of the line to the model with a
/// directive to call exactly that tool. Nothing here writes: the proposal
/// tools still need the user's Return.
struct ChatToolCommand: Identifiable, Equatable, Sendable {
    enum Family: Equatable, Sendable {
        case plate, calendar, slack, mail, float   // deterministic
        case memory                                  // deterministic, query required
        case todoAdd, eventCreate, eventMove, eventCancel, slackDraft  // grounded
    }
    let name: String      // "plate", typed after the slash
    let title: String     // "Read the plate"
    let detail: String    // one short line for the palette
    let family: Family
    var id: String { name }
    static let all: [ChatToolCommand] = [
        ChatToolCommand(name: "plate", title: "Read the plate", detail: "Your plate right now: tasks, waiting on, next days", family: .plate),
        ChatToolCommand(name: "calendar", title: "Read the calendar", detail: "Agenda, one day, free slots, or search", family: .calendar),
        ChatToolCommand(name: "slack", title: "Read Slack", detail: "Unreads, channels, threads, or search", family: .slack),
        ChatToolCommand(name: "mail", title: "Read work mail", detail: "Inbox, search a sender or words, one message", family: .mail),
        ChatToolCommand(name: "float", title: "Read Float", detail: "People, projects, tasks, time off, status", family: .float),
        ChatToolCommand(name: "memory", title: "Search memory", detail: "Your notes and decisions by words", family: .memory),
        ChatToolCommand(name: "todo", title: "Add a task", detail: "Propose an OpenBoard card; Return adds it", family: .todoAdd),
        ChatToolCommand(name: "event", title: "Add a calendar event", detail: "Propose a private hold; Return adds it", family: .eventCreate),
        ChatToolCommand(name: "move", title: "Move an event", detail: "Propose moving one solo event; Return moves it", family: .eventMove),
        ChatToolCommand(name: "cancel", title: "Cancel an event", detail: "Propose cancelling one solo event; Return cancels it", family: .eventCancel),
        ChatToolCommand(name: "draft", title: "Draft a Slack message", detail: "Propose a draft; Return saves it in Slack, nothing sent", family: .slackDraft),
    ]
}

/// What the composer does with a resolved line.
enum ChatToolCommandResolution: Equatable, Sendable {
    /// Run the tool now, with these JSON arguments (the same shape the
    /// model's tool call would carry).
    case run(command: ChatToolCommand, tool: String, arguments: String)
    /// Send the clean prompt to the model with a grounding directive to
    /// call exactly this tool.
    case ground(command: ChatToolCommand, tool: String, prompt: String)
    /// Shown as a local error, never sent, never run.
    case refused(command: ChatToolCommand, message: String)
}

/// Turns one typed composer line into a tool call, a grounded prompt or a
/// local refusal.
///
/// The read commands are the same validations `ChatToolbox` applies to the
/// model's own arguments, so a typed `/slack history #team` and a modelled
/// `read_slack` call can never disagree about what is allowed. Only values
/// the line actually carries are put in the arguments, except where the
/// toolbox has a default, which is written out so the call is the same one
/// every time.
enum ChatToolCommandResolver {
    /// Nil for a line that is not a chat-tool command. The caller handles
    /// built-ins (/new /clear), saved prompts and skills first or after.
    static func resolve(_ line: String) -> ChatToolCommandResolution? {
        let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.hasPrefix("/") else { return nil }
        let body = trimmed.dropFirst()
        let name = String(body.prefix { !$0.isWhitespace })
        guard let command = ChatToolCommand.all.first(where: { $0.name == name }) else { return nil }
        let rest = String(body.dropFirst(name.count)).trimmingCharacters(in: .whitespacesAndNewlines)
        let words = rest.split(whereSeparator: { $0.isWhitespace }).map(String.init)

        switch command.family {
        case .plate:
            return resolvePlate(command, words: words)
        case .calendar:
            return resolveCalendar(command, words: words)
        case .slack:
            return resolveSlack(command, words: words)
        case .mail:
            return resolveMail(command, words: words)
        case .float:
            return resolveFloat(command, words: words)
        case .memory:
            return resolveMemory(command, rest: rest)
        case .todoAdd:
            return ground(command, tool: ChatToolbox.Name.proposeTodoist, prompt: rest, action: "add")
        case .eventCreate:
            return ground(command, tool: ChatToolbox.Name.proposeEventCreate, prompt: rest, action: "add")
        case .eventMove:
            return ground(command, tool: ChatToolbox.Name.proposeEventMove, prompt: rest, action: "move")
        case .eventCancel:
            return ground(command, tool: ChatToolbox.Name.proposeEventCancel, prompt: rest, action: "cancel")
        case .slackDraft:
            return ground(command, tool: ChatToolbox.Name.proposeSlackDraft, prompt: rest, action: "draft")
        }
    }

    /// The directive the grounded turn carries, naming the exact tool.
    static func groundingDirective(for command: ChatToolCommand, tool: String) -> String {
        switch command.family {
        case .todoAdd:
            "The user typed the /todo command. The rest of the line is the task. Call \(ChatToolbox.Name.proposeTodoist) with it and nothing else."
        case .eventCreate:
            "The user typed the /event command. The rest of the line is the event: subject and time. Call \(ChatToolbox.Name.proposeEventCreate) with it and nothing else."
        case .eventMove:
            "The user typed the /move command. The rest of the line names the event and the new time. Call \(ChatToolbox.Name.proposeEventMove) with it and nothing else."
        case .eventCancel:
            "The user typed the /cancel command. The rest of the line names the event to cancel. Call \(ChatToolbox.Name.proposeEventCancel) with it and nothing else."
        case .slackDraft:
            "The user typed the /draft command. The rest of the line is the message and its destination. Call \(ChatToolbox.Name.proposeSlackDraft) with it and nothing else."
        case .plate, .calendar, .slack, .mail, .float, .memory:
            "The user typed the /\(command.name) command. Call \(tool) with the rest of the line and nothing else."
        }
    }

    // MARK: - Deterministic forms

    private static func resolvePlate(_ command: ChatToolCommand, words: [String]) -> ChatToolCommandResolution {
        guard words.isEmpty else { return .refused(command: command, message: "plate takes no arguments") }
        return .run(
            command: command,
            tool: ChatToolbox.Name.showPlate,
            arguments: arguments([("refresh", .flag(false))])
        )
    }

    private static func resolveCalendar(_ command: ChatToolCommand, words: [String]) -> ChatToolCommandResolution {
        guard let subverb = words.first else {
            return .run(command: command, tool: ChatToolbox.Name.readCalendar, arguments: arguments([("mode", .text("agenda"))]))
        }
        let tail = Array(words.dropFirst())
        switch subverb {
        case "agenda":
            guard tail.isEmpty else {
                return .refused(command: command, message: "calendar agenda takes no arguments")
            }
            return .run(command: command, tool: ChatToolbox.Name.readCalendar, arguments: arguments([("mode", .text("agenda"))]))
        case "day":
            guard tail.count == 1, tail[0].wholeMatch(of: /\d{4}-\d{2}-\d{2}/) != nil else {
                return .refused(command: command, message: "calendar day needs a date as yyyy-MM-dd")
            }
            return .run(
                command: command,
                tool: ChatToolbox.Name.readCalendar,
                arguments: arguments([("mode", .text("day")), ("date", .text(tail[0]))])
            )
        case "free":
            guard tail.count <= 1 else {
                return .refused(command: command, message: "calendar free takes minutes only")
            }
            var minutes = 60
            if let token = tail.first {
                guard let value = Int(token) else {
                    return .refused(command: command, message: "calendar free needs minutes as a whole number, such as 60")
                }
                minutes = min(max(value, 15), 480)
            }
            return .run(
                command: command,
                tool: ChatToolbox.Name.readCalendar,
                arguments: arguments([("mode", .text("free")), ("minutes", .number(minutes))])
            )
        case "search":
            let query = tail.joined(separator: " ")
            guard !query.isEmpty else {
                return .refused(command: command, message: "calendar search needs words to find")
            }
            return .run(
                command: command,
                tool: ChatToolbox.Name.readCalendar,
                arguments: arguments([("mode", .text("search")), ("query", .text(String(query.prefix(100))))])
            )
        default:
            return .refused(command: command, message: "calendar is agenda, day, free or search")
        }
    }

    private static func resolveSlack(_ command: ChatToolCommand, words: [String]) -> ChatToolCommandResolution {
        // One channel, DM or raw id, or several separated by commas.
        func isChannelList(_ text: String) -> Bool {
            text.wholeMatch(of: /[#@][A-Za-z0-9._-]+(,[#@][A-Za-z0-9._-]+)*/) != nil
        }
        func isSpan(_ text: String) -> Bool {
            text.wholeMatch(of: /\d+[mhd]/) != nil
        }
        func read(_ pairs: [(String, ArgumentValue)]) -> ChatToolCommandResolution {
            .run(command: command, tool: ChatToolbox.Name.readSlack, arguments: arguments(pairs))
        }

        guard let subverb = words.first else {
            return read([("mode", .text("unreads"))])
        }
        let tail = Array(words.dropFirst())
        switch subverb {
        case "unreads":
            guard tail.isEmpty else {
                return .refused(command: command, message: "slack unreads takes no arguments")
            }
            return read([("mode", .text("unreads"))])
        case "new":
            guard tail.count <= 1 else {
                return .refused(command: command, message: "slack new takes one span such as 90m")
            }
            let since = tail.first ?? "90m"
            guard isSpan(since) else {
                return .refused(command: command, message: "slack new needs since as a span such as \"90m\", \"3h\" or \"2d\"")
            }
            return read([("mode", .text("new")), ("since", .text(since))])
        case "history":
            // The channel list is one argument ("#a,@b" with no space),
            // exactly as `read_slack` reads it. A trailing whole number is
            // the limit.
            guard let channel = tail.first, isChannelList(channel) else {
                return .refused(command: command, message: "slack history needs channel as \"#channel\", \"@person\", or several separated by commas")
            }
            guard tail.count <= 2 else {
                return .refused(command: command, message: "slack history takes channel and an optional limit")
            }
            var limit = 15
            if tail.count == 2 {
                guard let value = Int(tail[1]) else {
                    return .refused(command: command, message: "slack history limit is a whole number from 1 to 50")
                }
                limit = min(max(value, 1), 50)
            }
            return read([("mode", .text("history")), ("channel", .text(channel)), ("limit", .number(limit))])
        case "replies":
            if let link = tail.first, link.hasPrefix("https://") {
                guard tail.count == 1 else {
                    return .refused(command: command, message: "slack replies takes one link")
                }
                return read([("mode", .text("replies")), ("link", .text(link))])
            }
            guard tail.count == 2, isChannelList(tail[0]), SlackDraftProposal.isValidThreadTS(tail[1]) else {
                return .refused(
                    command: command,
                    message: "slack replies needs a full https:// link, or channel and thread_ts such as 1765000000.000100"
                )
            }
            return read([
                ("mode", .text("replies")),
                ("channel", .text(tail[0])),
                ("thread_ts", .text(tail[1])),
            ])
        case "search":
            let query = tail.joined(separator: " ")
            guard !query.isEmpty else {
                return .refused(command: command, message: "slack search needs words to find")
            }
            return read([("mode", .text("search")), ("query", .text(String(query.prefix(200))))])
        default:
            return .refused(command: command, message: "slack is unreads, new, history, replies or search")
        }
    }

    private static func resolveMail(_ command: ChatToolCommand, words: [String]) -> ChatToolCommandResolution {
        func read(_ pairs: [(String, ArgumentValue)]) -> ChatToolCommandResolution {
            .run(command: command, tool: ChatToolbox.Name.readMail, arguments: arguments(pairs))
        }

        guard let subverb = words.first else {
            return read([("mode", .text("inbox")), ("limit", .number(20))])
        }
        let tail = Array(words.dropFirst())
        switch subverb {
        case "from":
            // `/mail from Pat` is the short form of `/mail search from Pat`.
            let name = tail.joined(separator: " ").trimmingCharacters(in: .whitespaces)
            guard !name.isEmpty else {
                return .refused(command: command, message: "mail from needs a sender's name")
            }
            return read([("mode", .text("search")), ("from", .text(String(name.prefix(120))))])
        case "inbox":
            var limit = 20
            var unread = false
            for token in tail {
                if token == "unread" || token == "--unread" {
                    unread = true
                } else if let value = Int(token) {
                    limit = min(max(value, 1), 100)
                } else {
                    return .refused(command: command, message: "mail inbox takes a limit from 1 to 100 and unread")
                }
            }
            var pairs: [(String, ArgumentValue)] = [("mode", .text("inbox")), ("limit", .number(limit))]
            if unread { pairs.append(("unread", .flag(true))) }
            return read(pairs)
        case "search":
            var rest = tail
            var days: Int?
            if let index = rest.firstIndex(of: "days") {
                guard index + 1 < rest.count, let value = Int(rest[index + 1]) else {
                    return .refused(command: command, message: "mail search days is a whole number from 1 to 90")
                }
                guard (1...90).contains(value) else {
                    return .refused(command: command, message: "mail search days is a whole number from 1 to 90")
                }
                days = value
                rest.removeSubrange(index...(index + 1))
            }
            var pairs: [(String, ArgumentValue)] = [("mode", .text("search"))]
            if rest.first == "from" {
                let name = rest.dropFirst().joined(separator: " ").trimmingCharacters(in: .whitespaces)
                guard !name.isEmpty else {
                    return .refused(command: command, message: "mail search from needs a name")
                }
                pairs.append(("from", .text(String(name.prefix(120)))))
            } else {
                let query = rest.joined(separator: " ").trimmingCharacters(in: .whitespaces)
                guard !query.isEmpty else {
                    return .refused(command: command, message: "mail search needs words to find or a sender's name after from")
                }
                pairs.append(("query", .text(String(query.prefix(200)))))
            }
            if let days { pairs.append(("days", .number(days))) }
            return read(pairs)
        case "show", "thread":
            guard tail.count == 1, tail[0].wholeMatch(of: /[A-Za-z0-9+\/=_-]{20,200}/) != nil else {
                return .refused(command: command, message: "mail \(subverb) needs the message id from an earlier read")
            }
            return read([("mode", .text(subverb)), ("id", .text(tail[0]))])
        default:
            return .refused(command: command, message: "mail is inbox, search, show or thread")
        }
    }

    private static func resolveFloat(_ command: ChatToolCommand, words: [String]) -> ChatToolCommandResolution {
        // The script's own allowlist, as the toolbox reads it, so the command
        // and the tool can never disagree about which resources exist.
        guard let resource = words.first else {
            return .run(
                command: command,
                tool: ChatToolbox.Name.readFloat,
                arguments: arguments([("resource", .text("people"))])
            )
        }
        guard ChatToolbox.floatReads.contains(resource) else {
            return .refused(command: command, message: "float is people, projects, tasks, timeoffs or status")
        }
        let tail = Array(words.dropFirst())
        guard tail.count <= 1 else {
            return .refused(command: command, message: "float takes one KEY=VALUE query, such as name=Sam")
        }
        var pairs: [(String, ArgumentValue)] = [("resource", .text(resource))]
        if let query = tail.first {
            guard query.count <= 200, query.wholeMatch(of: /[a-z_-]+=.+/) != nil else {
                return .refused(command: command, message: "float query is one KEY=VALUE pair, such as name=Sam")
            }
            pairs.append(("query", .text(query)))
        }
        return .run(command: command, tool: ChatToolbox.Name.readFloat, arguments: arguments(pairs))
    }

    private static func resolveMemory(_ command: ChatToolCommand, rest: String) -> ChatToolCommandResolution {
        guard !rest.isEmpty else {
            return .refused(command: command, message: "memory needs words to search")
        }
        return .run(
            command: command,
            tool: ChatToolbox.Name.recallMemory,
            arguments: arguments([("query", .text(String(rest.prefix(200))))])
        )
    }

    // MARK: - Grounded forms

    private static func ground(
        _ command: ChatToolCommand,
        tool: String,
        prompt: String,
        action: String
    ) -> ChatToolCommandResolution {
        let text = prompt.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else {
            return .refused(command: command, message: "\(command.name) needs words: what to \(action)")
        }
        return .ground(command: command, tool: tool, prompt: String(text.prefix(1000)))
    }

    // MARK: - Argument JSON

    /// One value in the tool call's arguments, kept in the order the tool
    /// schemas list them so the same line always makes the same string.
    private enum ArgumentValue {
        case text(String)
        case number(Int)
        case flag(Bool)

        var json: String {
            switch self {
            case .text(let value): Self.quoted(value)
            case .number(let value): String(value)
            case .flag(let value): value ? "true" : "false"
            }
        }

        /// One JSON string literal, escaped by the same encoder the request
        /// body uses, so a quote in a search never breaks the JSON. Slashes
        /// stay as typed: a Slack link reads back as the user wrote it.
        static func quoted(_ text: String) -> String {
            guard let data = try? JSONSerialization.data(withJSONObject: [text], options: [.withoutEscapingSlashes]),
                  let array = String(data: data, encoding: .utf8),
                  array.count >= 2
            else { return "\"\"" }
            return String(array.dropFirst().dropLast())
        }
    }

    private static func arguments(_ pairs: [(String, ArgumentValue)]) -> String {
        let body = pairs.map { pair in
            "\"\(pair.0)\":\(pair.1.json)"
        }.joined(separator: ",")
        return "{\(body)}"
    }
}
