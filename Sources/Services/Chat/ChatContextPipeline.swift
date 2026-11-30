import Foundation
import HouseChatCore

/// Turns the retrieval decision plus a request's attachments into the exact
/// context the model receives.
///
/// Two jobs, both deterministic and local:
/// 1. **Scope.** `ContextDecision.execution` is enforced on the message
///    list: `.currentSource` keeps only the newest question's attachments,
///    `.history` drops that turn's, `.none` drops every attachment block.
/// 2. **Passages.** A document-backed source goes through
///    `HouseChatCore.DocumentContext`, so the model gets selected chunks
///    with their page/slide/sheet citations, an honest "nothing matched"
///    line, or an explicit partial/coverage line, inside the 200,000
///    per-attachment, 400,000 per-request, and model-window budgets.
enum ChatContextPipeline {
    /// The message list with out-of-scope attachment references removed.
    /// The saved chat is untouched: this is the request copy only.
    static func scopedMessages(_ messages: [QuickMessage], execution: String?) -> [QuickMessage] {
        guard let execution, let scope = RetrievalScope(rawValue: execution) else { return messages }
        guard let currentIndex = messages.lastIndex(where: { $0.role == .user }) else { return messages }
        var result = messages
        for index in result.indices where result[index].role == .user {
            let keep: Bool
            switch scope {
            case .none: keep = false
            case .currentSource: keep = index == currentIndex
            case .history: keep = index != currentIndex
            case .currentSourceAndHistory: keep = true
            }
            if !keep { result[index].attachments = nil }
        }
        return result
    }

    /// The passage plan for the document-backed sources, in the caller's
    /// order. Sources without a shared extraction contribute text through
    /// the ordinary attachment path instead.
    static func plan(
        contents: [AttachmentContent],
        question: String,
        budget: Int,
        context: DocumentContext = .standard,
        policy: ContextPolicy = .standard
    ) -> SelectionPlan {
        let documents = contents.compactMap { content -> AttachmentDocument? in
            guard let document = content.extractedDocument else { return nil }
            return AttachmentDocument(attachmentID: content.ref.id.uuidString, document: document)
        }
        return context.select(
            query: cleanedQuery(from: question),
            documents: documents,
            budget: budget,
            intent: policy.classify(question)
        )
    }

    /// `[attachment id: rendered block]` for every document-backed source.
    ///
    /// When a document fits inside its share of `budget`, the whole document is
    /// sent with its section citations rather than being chopped at
    /// `DocumentContext`'s 2,000-character threshold or dropped on a lexical
    /// mismatch. Only documents that exceed the budget fall back to passage
    /// selection, and a lexical no-match on an over-budget document falls back
    /// to distributed coverage so the model still sees representative passages
    /// with an explicit partial-coverage note.
    static func blocks(
        contents: [AttachmentContent],
        question: String,
        budget: Int,
        context: DocumentContext = .standard,
        policy: ContextPolicy = .standard
    ) -> [UUID: String] {
        let docContents = contents.filter { $0.extractedDocument != nil }
        guard !docContents.isEmpty else { return [:] }

        // Fast path: when every document-backed source fits in the budget
        // whole, send each one intact with its page/slide/sheet labels.
        var wholeBlocks: [(content: AttachmentContent, block: String?)] = []
        var totalWholeChars = 0
        for content in docContents {
            let rendered = wholeDocumentBlock(for: content)
            wholeBlocks.append((content, rendered))
            totalWholeChars += rendered?.count ?? 0
        }
        if totalWholeChars <= budget {
            var result: [UUID: String] = [:]
            for entry in wholeBlocks {
                if let rendered = entry.block {
                    result[entry.content.ref.id] = rendered
                } else {
                    result[entry.content.ref.id] = "[\(entry.content.ref.name) has no readable text.]"
                }
            }
            return result
        }

        // Over-budget path: use passage selection sized to the actual budget
        // (not capped at 12 chunks = 24 KB), strip stopwords so real terms
        // drive ranking, and fall back to distributed coverage on a no-match.
        let chunkSize = max(1, context.configuration.chunkCharacters)
        var config = context.configuration
        config.maximumChunksPerAttachment = max(
            config.maximumChunksPerAttachment,
            min(100, max(1, budget / chunkSize))
        )
        let sizedContext = DocumentContext(configuration: config)
        let intent = policy.classify(question)
        let query = cleanedQuery(from: question)

        var remaining = max(0, budget)
        var result: [UUID: String] = [:]
        for entry in wholeBlocks {
            let content = entry.content
            guard let document = content.extractedDocument else { continue }
            guard let whole = entry.block else {
                result[content.ref.id] = "[\(content.ref.name) has no readable text.]"
                continue
            }
            if whole.count <= remaining && whole.count <= AttachmentLimits.charactersPerAttachment {
                result[content.ref.id] = whole
                remaining = max(0, remaining - whole.count)
                continue
            }
            let docBudget = min(remaining, AttachmentLimits.charactersPerAttachment)
            let chunkSet = sizedContext.chunkSet(for: document, attachmentID: content.ref.id.uuidString)
            var selection = sizedContext.select(
                query: query,
                in: chunkSet,
                budget: docBudget,
                intent: intent
            )
            if selection.reason == .noMatch && docBudget > 0 {
                selection = sizedContext.select(
                    query: query,
                    in: chunkSet,
                    budget: docBudget,
                    intent: QuestionIntent(asksForBroadSummary: true)
                )
            }
            let rendered = block(for: selection, content: content)
            result[content.ref.id] = rendered
            remaining = max(0, remaining - rendered.count)
        }
        return result
    }

    /// Renders a whole document with its section labels, or `nil` when it has
    /// no readable text.
    static func wholeDocumentBlock(for content: AttachmentContent) -> String? {
        guard let document = content.extractedDocument else { return nil }
        let name = content.ref.name
        let sections = document.sections.filter { !$0.text.isEmpty }
        if !sections.isEmpty {
            var lines: [String] = []
            for section in sections {
                let label = section.label.map { "\(name) · \($0)" } ?? name
                lines.append("[\(label)]")
                lines.append(section.text)
            }
            return lines.joined(separator: "\n")
        }
        guard let text = document.text, !text.isEmpty else { return nil }
        return "[\(name)]\n\(text)"
    }

    /// Removes high-frequency English stopwords so lexical passage ranking
    /// scores content terms instead of "what", "this", "does", or "about".
    /// Falls back to the original question when every word was a stopword.
    static func cleanedQuery(from question: String) -> String {
        let parts = question.split(whereSeparator: { $0.isWhitespace })
        let filtered = parts.filter { part in
            let lowered = part.lowercased().trimmingCharacters(in: .punctuationCharacters)
            return !lowered.isEmpty && !englishStopwords.contains(lowered)
        }
        guard !filtered.isEmpty else { return question }
        return filtered.joined(separator: " ")
    }

    private static let englishStopwords: Set<String> = [
        "a", "about", "an", "and", "any", "are", "as", "at", "be", "been", "being",
        "but", "by", "can", "could", "did", "do", "does", "for", "from", "had",
        "has", "have", "he", "her", "here", "him", "his", "how", "i", "if", "in",
        "into", "is", "it", "its", "just", "me", "my", "no", "not", "of", "on",
        "or", "our", "out", "please", "say", "says", "she", "should", "so", "some",
        "tell", "than", "that", "the", "their", "them", "then", "there", "these",
        "they", "this", "those", "to", "too", "up", "us", "very", "was", "we",
        "were", "what", "when", "where", "which", "who", "why", "will", "with",
        "would", "you", "your",
    ]

    /// One source's block body: cited passages, or the honest line for a
    /// no-match, an empty document, or a budget cut.
    static func block(for selection: ChunkSelection, content: AttachmentContent) -> String {
        let name = content.ref.name
        guard !selection.chunks.isEmpty else {
            switch selection.reason {
            case .noMatch:
                return "[No passage in \(name) matched the question. The file was searched and nothing matched; do not invent its contents.]"
            case .emptyDocument:
                return "[\(name) has no readable text.]"
            case .budgetExhausted:
                return "[\(selection.note ?? "No room left in the request budget for \(name).")]"
            case .wholeDocument, .rankedMatches, .distributedCoverage:
                return "[\(selection.note ?? "No passage from \(name) was included.")]"
            }
        }
        var lines: [String] = []
        for chunk in selection.chunks {
            let label = chunk.label.map { "\(name) · \($0)" } ?? name
            lines.append("[\(label)]")
            lines.append(chunk.text)
        }
        if !selection.isComplete {
            let coverage = selection.labels.isEmpty
                ? "a selection of passages"
                : selection.labels.joined(separator: ", ")
            let cut = selection.truncatedByBudget ? " The budget stopped the selection." : ""
            lines.append("[Partial: included \(coverage) of \(name).\(cut) This is not the whole document; say so if it matters.]")
        }
        return lines.joined(separator: "\n")
    }

    /// The passage budget for one request: the hard 400,000 per-request
    /// ceiling, the 200,000 per-attachment ceiling, and the answering
    /// model's own share, whichever is smallest.
    static func documentBudget(modelShare: Int, attachmentCount: Int) -> Int {
        let perAttachmentCeiling = AttachmentLimits.charactersPerAttachment * max(1, attachmentCount)
        return min(min(AttachmentLimits.charactersPerMessage, perAttachmentCeiling), modelShare)
    }
}
