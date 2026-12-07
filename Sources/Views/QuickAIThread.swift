import AppKit
import SwiftUI
import HouseDesign

/// The Quick AI thread: user turns as pills on the right, answers as prose
/// on the left, the tool and status lines, the question card when the model
/// asks, the "↓ Latest" chip, and every scroll the thread makes. One view
/// for the Quick AI surface and the AI Chat window, so the two never drift.
///
/// The thread is one centred column as wide as on the standard 750-wide
/// surface (`QuickAIView.threadColumnWidth`), narrower when the window is.
struct QuickAIThread: View {
    @Bindable var viewModel: QuickViewModel
    /// Find in Chat's hits (AI Chat): each drawn in the hover fill inside
    /// the text, the current one in the selection fill. Nil on the Quick AI
    /// surface.
    var find: ThreadFindHighlights? = nil
    /// Where the current hit sits under its message's head, once laid out.
    var onFindHitOffset: ((FindHit, CGFloat) -> Void)? = nil
    /// Where the thread is scrolled. Every scroll the thread makes goes
    /// through it: to a message's head, to an edge, or by a page.
    @State private var threadPosition = ScrollPosition()
    /// The thread's last reported geometry, for a page's size and bounds.
    @State private var threadGeometry = ThreadGeometry()
    /// Whether the thread is still, tracked by the reader, or animating a
    /// scroll it was asked for.
    @State private var scrollPhase = ScrollPhase.idle
    /// Where laid-out turns start in the thread's content, and a find
    /// scroll waiting for its message to be laid out. Not observed: a
    /// geometry report must never redraw the thread.
    @State private var turnGeometry = TurnGeometry()
    /// The open chat's durable record, read for the answer details under the
    /// thread. Read-only: the view model owns the archive, and nothing here
    /// writes to it.
    @State private var archiveProjection = ChatArchiveProjection.unavailable
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// The question the thread scrolled to the top of when it was sent, and
    /// the empty space reserved under its answer: the room the view still has
    /// below the question, so the view stays put while the answer fits. An
    /// answer that outgrows it keeps its question at the top as well.
    @State private var anchoredTurnID: UUID?
    @State private var reservedHeight: CGFloat = 0
    @State private var knownConversationID: UUID?
    /// The chat whose first screen has landed. Another chat is drawn at
    /// opacity 0 until its view reaches where it opens (the saved anchor, or
    /// the bottom), so the jump from the top never shows; a short timer
    /// reveals it regardless.
    @State private var revealedChatID: UUID?
    @State private var revealTask: Task<Void, Never>?
    /// When the status line's current text began, for its running seconds.
    @State private var statusSince = Date()
    private static let revealTimeout = Duration.milliseconds(400)

    /// The thread's content, where `scrollTo(y:)` measures from.
    private nonisolated static let contentSpace = "quick-ai-thread-content"

    /// One message's own coordinate space, where a find hit is measured.
    nonisolated static func turnSpace(_ id: UUID) -> String { "quick-ai-turn-\(id.uuidString)" }

    private static let threadErrorID = "quick-ai-thread-error"
    private static let liveAnswerID = "quick-ai-live-answer"
    private static let detachedQuestionID = "quick-ai-detached-question"
    private static let detachedAnswerID = "quick-ai-detached-answer"
    private static let statusLineID = "quick-ai-status"
    private static let reasoningID = "quick-ai-reasoning"
    private static let webSearchNoteID = "quick-ai-web-search"
    private static let threadNoticeID = "quick-ai-thread-notice"

    // MARK: - Thread

    private var lastUserMessageID: UUID? {
        viewModel.conversationMessages.last { $0.role == .user }?.id
    }

    /// The question that is not yet a turn of the thread, drawn as its own
    /// pill: the one being asked while the web search runs (the user
    /// message joins the thread only when the model is called), the one a
    /// detached answer (a local answer) belongs to, and any
    /// question with no chat behind it.
    private var pendingQuestion: String? {
        if let question = viewModel.pendingQuestion, !question.isEmpty,
           viewModel.isStreaming || viewModel.quickAIDetachedAnswer != nil {
            return question
        }
        // An answer with no chat behind it (a command's output, for one).
        if viewModel.currentConversation == nil,
           let question = viewModel.lastQuestion, !question.isEmpty {
            return question
        }
        return nil
    }

    /// The empty surface: one faint line naming the ways in, centred in
    /// the space the thread will take.
    private func emptyStateHints(_ hints: [String]) -> some View {
        VStack(spacing: House.Spacing.xs) {
            ForEach(hints, id: \.self) { hint in
                Text(hint)
                    .font(AQDesign.TypeToken.body)
                    .foregroundStyle(AQDesign.ColorToken.textTertiary)
                    .lineLimit(1)
            }
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .accessibilityElement(children: .combine)
    }

    var body: some View {
        ScrollView(.vertical, showsIndicators: true) {
            LazyVStack(alignment: .leading, spacing: House.Spacing.md) {
                let pendingQuestion = pendingQuestion
                ForEach(viewModel.conversationMessages) { message in
                    turn(message)
                        .coordinateSpace(.named(Self.turnSpace(message.id)))
                        .onGeometryChange(for: CGFloat.self) { proxy in
                            proxy.frame(in: .named(Self.contentSpace)).minY
                        } action: { top in
                            turnGeometry.tops[message.id] = top
                            updateReservedHeight()
                            performPendingFindScroll(for: message.id)
                            if turnGeometry.anchoring == message.id { scrollToQuestion(message.id) }
                            if turnGeometry.restoring?.messageID == message.id { restoreAnchor() }
                        }
                        .onGeometryChange(for: CGFloat.self) { proxy in
                            proxy.frame(in: .named(Self.contentSpace)).maxY
                        } action: { bottom in
                            guard message.role == .assistant, message.id == viewModel.conversationMessages.last?.id else { return }
                            noteAnswerEnd(bottom)
                        }
                        .id(message.id)
                    // The search line belongs to the newest question;
                    // while that question is still pending it hangs
                    // under the pending pill instead.
                    // The search line and the lines of the calls still
                    // streaming belong to the newest question; while that
                    // question is pending they hang under its pill instead.
                    // A finished answer draws its own lines.
                    if pendingQuestion == nil, message.id == lastUserMessageID {
                        liveToolLines
                    }
                    // A provider error stays with the question it failed,
                    // in the tool line's place, with Retry.
                    if let error = viewModel.threadError, error.messageID == message.id {
                        threadErrorLine(error.message)
                            .id(Self.threadErrorID)
                    }
                }
                // A question that is not a thread turn (the one being
                // searched for, the one a command's output
                // belongs to, one with no chat behind it) still reads as a
                // turn: an answer never draws without its question.
                if let question = pendingQuestion {
                    userPill(MessageCollapseState(text: question, collapses: false), toggle: nil)
                        .id(Self.detachedQuestionID)
                    liveToolLines
                }
                // While the search itself runs its note is the status,
                // already drawn above; the dots take over once the model is
                // thinking.
                // A thinking model's reasoning, folded, in place of the dots
                // while it thinks; it stays above the answer as it streams.
                if viewModel.isStreaming, !viewModel.liveReasoning.isEmpty {
                    ReasoningFold(
                        text: viewModel.liveReasoning,
                        seconds: viewModel.liveReasoningSeconds,
                        startedAt: viewModel.liveReasoningStartedAt
                    )
                    .id(Self.reasoningID)
                }
                if viewModel.isStreaming,
                   viewModel.output.isEmpty,
                   viewModel.liveReasoning.isEmpty || viewModel.streamingStatus != nil,
                   viewModel.streamingStatus == nil || viewModel.streamingStatus != viewModel.webSearchNote {
                    statusLine
                        .id(Self.statusLineID)
                }
                if viewModel.isStreaming, !viewModel.output.isEmpty {
                    answerProse(viewModel.output, isStreaming: true, instanceID: "live-answer")
                        .onGeometryChange(for: CGFloat.self) { proxy in
                            proxy.frame(in: .named(Self.contentSpace)).maxY
                        } action: { bottom in
                            noteAnswerEnd(bottom)
                        }
                        .id(Self.liveAnswerID)
                }
                // A finished answer that is not the thread's last turn (a
                // command's output, a failed stream's
                // partial text) draws after the thread, whether or not a
                // chat is kept.
                if let answer = viewModel.quickAIDetachedAnswer {
                    answerProse(answer, isStreaming: false, instanceID: "answer")
                        .id(Self.detachedAnswerID)
                }
                // Where the thread went after Continue in pi, or what
                // happened to the chat (stopped, moved, deleted).
                if let notice = viewModel.threadNotice {
                    toolLine(notice, symbol: viewModel.threadNoticeSymbol)
                        .id(Self.threadNoticeID)
                }
                if anchoredTurnID != nil, anchoredTurnID == lastUserMessageID {
                    // Also what the turn's end is measured against: lazy
                    // layout only estimates the content's height.
                    Color.clear.frame(height: reservedHeight)
                        .onGeometryChange(for: CGFloat.self) { proxy in
                            proxy.frame(in: .named(Self.contentSpace)).minY
                        } action: { top in
                            turnGeometry.endTop = top
                            updateReservedHeight()
                        }
                }
            }
            .frame(maxWidth: QuickAIView.threadColumnWidth)
            .padding(.top, House.Spacing.md)
            .padding(.horizontal, House.Spacing.lg)
            .padding(.bottom, House.Spacing.md)
            // Centred in a window wider than the standard surface.
            .frame(maxWidth: .infinity)
            .coordinateSpace(.named(Self.contentSpace))
        }
        .scrollPosition($threadPosition)
        .onScrollGeometryChange(for: ThreadGeometry.self) { geometry in
            ThreadGeometry(
                top: geometry.visibleRect.minY,
                visibleHeight: geometry.visibleRect.height,
                contentHeight: geometry.contentSize.height
            )
        } action: { old, new in
            threadGeometry = new
            updateReservedHeight()
            // The new question is not in the lazy stack until the content
            // grows to hold it; a scroll to it before that finds nothing, so
            // it is asked again as the content lays out, until it reports.
            if let id = turnGeometry.anchoring, old.contentHeight != new.contentHeight || old.visibleHeight != new.visibleHeight { scrollToQuestion(id) }
            holdIfOutgrown()
            if turnGeometry.restoring != nil, old.contentHeight != new.contentHeight || old.visibleHeight != new.visibleHeight { restoreAnchor() }
            noteLanding(new)
            recordAnchor(new)
            // A scroll to the end lands short while the lazy stack still
            // estimates heights; once it re-measures, finish the move.
            if scrollPhase == .idle, old.contentHeight != new.contentHeight,
               turnGeometry.anchoring == nil, !isHoldingChat,
               new.distanceFromBottom > QuickViewModel.threadFollowThreshold { followBottom() }
            // Only the reader's own scroll (a gesture or a wheel tick, both
            // reported as interacting) decides whether it follows the
            // bottom. A scroll the thread made can land short while the lazy
            // stack still estimates heights, and re-measured rows shift the
            // view; neither is the reader leaving the end.
            // A held long answer stays held until the reader scrolls (which
            // clears the anchor) or asks for Latest.
            if !isHoldingChat, !(turnGeometry.roomReleased && turnGeometry.anchoring != nil) {
                viewModel.threadDidScroll(
                    distanceFromBottom: new.distanceFromBottom,
                    moved: old.top != new.top && (scrollPhase == .interacting || scrollPhase == .decelerating)
                )
            }
            releaseHoldAtEnd()
        }
        .onScrollPhaseChange { previous, phase in
            scrollPhase = phase
            // The reader's own scroll takes over from the pending anchor.
            if phase == .interacting || phase == .decelerating {
                turnGeometry.anchoring = nil
                turnGeometry.restoring = nil
            }
            // A scroll that just came to rest (the reader's, or an animated
            // one the thread made) is judged where it landed.
            if phase == .idle, previous != .idle {
                // A move the thread made (an animation) can end with new
                // text already below it; that only ever joins the bottom,
                // it never leaves it. Only the reader's own scroll does.
                // A scroll to the end sent before a long answer's hold can
                // land after it; that landing is not the reader going down
                // (Latest clears the anchor first), so the hold stands.
                let heldAtQuestion = previous == .animating && turnGeometry.roomReleased && turnGeometry.anchoring != nil
                if !heldAtQuestion {
                    viewModel.threadDidScroll(distanceFromBottom: threadGeometry.distanceFromBottom, moved: previous != .animating)
                }
                // The lazy stack re-estimates heights while an animated
                // scroll runs, so it can come to rest short of where it was
                // sent, with nothing left changing to send it again.
                if previous == .animating {
                    if let id = turnGeometry.anchoring { scrollToQuestion(id, animated: false) } else { followBottom() }
                }
            }
        }
        .overlay {
            let hints = viewModel.quickAIEmptyStateHints
            if !hints.isEmpty { emptyStateHints(hints) }
        }
        .overlay(alignment: .bottom) {
            // Nothing below a thread that fits its view, whatever the follow
            // flag says: a scroll to a message there never moves the view.
            if viewModel.showsJumpToLatest, !threadGeometry.fitsView { latestChip }
        }
        .onAppear {
            knownConversationID = viewModel.currentConversation?.id
            revealedChatID = knownConversationID
            followBottom()
        }
        // A new question goes to the top of the view, once; the answer then
        // fills the room under it. Declared before the follow handlers so
        // the reserved room is known when they run.
        .modifier(NewTurnAnchor(lastUserMessageID: lastUserMessageID, conversationID: viewModel.currentConversation?.id, reservedHeight: reservedHeight, roomUsedUp: {
            // Only a streaming answer's own growth; the estimates while a new
            // turn is first laid out must not pull the view to the end.
            // Seen a frame late: a new question drops the last turn's room to
            // zero for one frame before its own is reserved. Only room that is
            // still used up, under the newest question, lets go of it, and only
            // while the answer streams: an answer that had finished before its
            // room was measured keeps its question at the top, where the
            // lazy stack's re-measuring would otherwise move the view.
            guard reservedHeight == 0, !turnGeometry.roomReleased, !viewModel.canGrowQuickAI,
                  let id = anchoredTurnID, id == lastUserMessageID,
                  viewModel.isStreaming else { return }
            holdAtQuestion(id)
        }, questionChanged: questionChanged, conversationChanged: openedConversation))
        .onChange(of: viewModel.conversationMessages.count) { _, _ in followBottom() }
        .onChange(of: viewModel.output) { _, _ in followBottom() }
        .onChange(of: viewModel.isStreaming) { _, streaming in
            // An answer that outgrew the view in the same moment it ended,
            // before the room's change was seen: it is held like any other.
            if !streaming { holdIfOutgrown(); releaseHoldAtEnd() }
            followBottom()
        }
        .onChange(of: viewModel.streamingStatus) { _, _ in
            statusSince = Date()
            followBottom()
        }
        .onChange(of: viewModel.threadError) { _, _ in followBottom() }
        .onChange(of: viewModel.liveToolRecords.count) { _, _ in followBottom() }
        .onChange(of: viewModel.threadNotice) { _, notice in
            followBottom()
            guard let notice else { return }
            NSAccessibility.post(
                element: NSApplication.shared,
                notification: .announcementRequested,
                userInfo: [
                    .announcement: notice,
                    .priority: NSAccessibilityPriorityLevel.medium.rawValue,
                ]
            )
        }
        // A new question (or another chat) follows the bottom again.
        .onChange(of: viewModel.isThreadFollowingBottom) { _, follows in
            if follows { followBottom() }
        }
        // Show more and Collapse, the page keys, ⌘↑ ⌘↓, and the chip.
        .onChange(of: viewModel.threadScrollRequest) { _, request in
            guard let request else { return }
            scroll(to: request.target)
        }
        .opacity(isHoldingChat ? 0 : 1)
        .animation(isHoldingChat ? nil : ChatMotion.fastAnimation(reduceMotion: reduceMotion), value: isHoldingChat)
        .accessibilityLabel("Conversation with \(viewModel.activeModelDisplay)")
        .task(id: archiveLoadKey) { await reloadArchiveProjection() }
    }

    /// What re-reads the archive: the chat, its turn count, and whether an
    /// answer just stopped streaming (the answer's receipt is written then).
    private struct ArchiveLoadKey: Equatable {
        var conversationID: UUID?
        var turnCount: Int
        var isStreaming: Bool
        var landedRevision: Int
    }

    private var archiveLoadKey: ArchiveLoadKey {
        ArchiveLoadKey(
            conversationID: viewModel.currentConversation?.id,
            turnCount: viewModel.conversationMessages.count,
            isStreaming: viewModel.isStreaming,
            landedRevision: viewModel.archiveLandedRevision
        )
    }

    private func reloadArchiveProjection() async {
        let key = archiveLoadKey
        let projection = await ChatArchiveProjection.load(
            from: viewModel.chatArchive,
            conversationID: key.conversationID
        )
        // A cancelled load can still finish its archive reads. Only the
        // current chat and turn may publish their receipts and sources.
        guard !Task.isCancelled, archiveLoadKey == key else { return }
        archiveProjection = projection
    }

    /// What the thread's scroll view reports: where its view is, how tall
    /// the view is, and how tall the content.
    struct ThreadGeometry: Equatable {
        var top: CGFloat = 0
        var visibleHeight: CGFloat = 0
        var contentHeight: CGFloat = 0

        var distanceFromBottom: CGFloat { contentHeight - (top + visibleHeight) }
        /// The whole thread is in view. False before the first report.
        var fitsView: Bool { visibleHeight > 0 && contentHeight <= visibleHeight }
        /// The furthest down the view can go.
        var maximumTop: CGFloat { max(0, contentHeight - visibleHeight) }
        /// One page: the view's height less a line of overlap to keep place.
        var page: CGFloat { max(visibleHeight - House.Spacing.xxxl, House.Spacing.xxxl) }

        /// The view's top that puts a find hit at content `y` a third of
        /// the way down the view, inside the scroll range.
        func findScrollTop(hitAt y: CGFloat) -> CGFloat {
            min(max(0, y - visibleHeight / 3), maximumTop)
        }
    }

    /// Laid-out turns' tops in the content, and the find scroll waiting for
    /// one. A reference the view keeps, so writing it never redraws.
    @MainActor final class TurnGeometry {
        var tops: [UUID: CGFloat] = [:]
        var pending: (id: UUID, offset: CGFloat)?
        /// The question sent to the top, waiting to be laid out.
        var anchoring: UUID?
        /// Where the space under the newest turn starts: the turn's measured end.
        var endTop: CGFloat?
        /// Where the newest answer ends, measured on the answer itself. The
        /// space under it is the lazy stack's last row: once the answer
        /// outgrows the view that row is off screen and its `endTop` stops
        /// being reported, while the answer, still in view, keeps reporting.
        var answerEnd: CGFloat?
        /// The newest answer outgrew the room under its question while it
        /// streamed: no room is reserved under that turn again.
        var roomReleased = false
        /// Lands an animated scroll to the anchored question that has not
        /// finished by the time it should have.
        var landing: Task<Void, Never>?
        /// Asks for the end once more after the follow's moves have stopped.
        var settling: Task<Void, Never>?
        /// Where an opened chat was left, until the view has landed there.
        var restoring: ThreadScrollAnchor?
    }

    /// "↓ Latest": the reader scrolled up from newer text. Clicking it, or
    /// `⌘↓`, goes back to the bottom and follows it again.
    private var latestChip: some View {
        Button {
            viewModel.scrollThread(.bottom)
        } label: {
            HouseChip(text: "Latest", icon: "arrow.down", keys: Self.jumpToLatestKeys)
                .raisedCard(radius: AQDesign.fieldCornerRadius, fill: AQDesign.ColorToken.raisedSurface)
                .houseShadow(AQDesign.Shadow.card)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .padding(.bottom, House.Spacing.xs)
        .accessibilityLabel("Jump to latest")
        .help("Jump to latest (\(Self.jumpToLatestKeys.joined()))")
    }

    /// The key the chip names: ⌘↓.
    static let jumpToLatestKeys = ["⌘", "↓"]

    @ViewBuilder
    private func turn(_ message: QuickMessage) -> some View {
        switch message.role {
        case .user:
            VStack(alignment: .trailing, spacing: House.Spacing.xs) {
                // The question's attachments sit over its pill, read only.
                if !message.attachmentRefs.isEmpty {
                    pillChips(for: message)
                }
                userPill(
                    viewModel.collapseState(for: message),
                    showsShortcut: viewModel.showsCollapseShortcut(for: message),
                    findRanges: find?.ranges(in: message.id, part: .question) ?? [],
                    findCurrent: find?.current(in: message.id).flatMap { $0.part == .question ? $0 : nil }
                ) {
                    viewModel.toggleTranscriptMessage(message.id)
                }
            }
        case .system:
            // Never a saved turn; nothing to draw if one ever arrives.
            EmptyView()
        case .assistant:
            answerTurn(message)
        }
    }

    /// A sent question's chips: a click opens the file in Quick Look or the
    /// link in the browser; a "Not loaded" chip offers Re-attach.
    private func pillChips(for message: QuickMessage) -> some View {
        let refs = Dictionary(message.attachmentRefs.map { ($0.id.uuidString, $0) }, uniquingKeysWith: { first, _ in first })
        return AttachmentPillChips(
            chips: viewModel.attachmentChips(for: message),
            onOpen: { chip in
                guard let ref = refs[chip.id] else { return }
                if let url = viewModel.attachmentFileURL(ref) {
                    AttachmentQuickLook.shared.preview(url)
                } else {
                    viewModel.openAttachment(ref)
                }
            },
            onReattach: { chip in
                if let ref = refs[chip.id] { viewModel.reattach(ref) }
            },
            canReattach: { chip in
                refs[chip.id].map(viewModel.canReattach) ?? false
            }
        )
        .frame(maxWidth: House.Layout.quickAIAnswerMaxWidth, alignment: .trailing)
        .frame(maxWidth: .infinity, alignment: .trailing)
    }

    /// An answer with what its tools left: the tool lines above the prose,
    /// the sources under it, and a Capture to Memory checkmark last. Saved
    /// with the chat, so a reopened chat draws the same lines.
    private func answerTurn(_ message: QuickMessage) -> some View {
        let records = message.tools
        let sources = message.sources
        let above = records.filter(\.drawsAboveAnswer)
        return VStack(alignment: .leading, spacing: House.Spacing.md) {
            if !above.isEmpty {
                toolLineGroup(above.map(\.activityLine))
            }
            if let reasoning = message.reasoning {
                ReasoningFold(text: reasoning.text, seconds: reasoning.seconds)
            }
            // Answers never collapse: Raycast folds only what you send.
            answerProse(
                message.content,
                isStreaming: false,
                instanceID: "message-\(message.id.uuidString)",
                messageID: message.id
            )
            if !sources.isEmpty {
                sourceList(sources)
            }
            // The durable receipt and the material the question carried,
            // shown in AI Chat and optionally in Quick AI (Settings › General).
            if viewModel.isAIChatWindow || viewModel.settings.showQuickAIAnswerDetails {
                if let archived = archiveProjection.turn(message.id) {
                    let conversationID = viewModel.currentConversation?.id.uuidString
                    ChatAnswerContextRecord(
                        summary: ChatAnswerReceiptSummary(
                            answer: archived,
                            question: archiveProjection.question(before: message.id),
                            projection: archiveProjection
                        ),
                        archiveFailure: nil,
                        onOpen: {
                            await ChatRetainedMaterialIO.open(
                                $0,
                                conversationID: conversationID,
                                archive: viewModel.chatArchive
                            )
                        },
                        onExport: {
                            await ChatRetainedMaterialIO.export(
                                $0,
                                conversationID: conversationID,
                                archive: viewModel.chatArchive
                            )
                        }
                    )
                } else if let failure = archiveProjection.loadFailure {
                    ChatAnswerContextRecord(summary: .unrecorded, archiveFailure: failure)
                }
            }
            ForEach(Array(records.filter { !$0.drawsAboveAnswer }.enumerated()), id: \.offset) { _, record in
                if record.kind == .todoistProposal, let proposal = record.proposal {
                    if !viewModel.isTodoistProposalAdded(proposal, in: message) {
                        todoistProposalRow(proposal, answerID: message.id)
                    }
                } else if record.kind == .changeProposal, let change = record.change {
                    if !viewModel.isChangeDone(change, in: message) {
                        changeProposalRow(change, answerID: message.id)
                    }
                } else if record.kind == .eventCreateProposal, let proposal = record.event {
                    if !viewModel.isEventProposalAdded(proposal, in: message) {
                        eventCreateProposalRow(proposal, answerID: message.id)
                    }
                } else if record.kind == .slackDraftProposal, let proposal = record.slackDraft {
                    if !viewModel.isSlackDraftDrafted(proposal, in: message) {
                        slackDraftProposalRow(proposal, answerID: message.id)
                    }
                } else {
                    toolLine(record.summary, symbol: record.systemImage)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// A task the model proposed: the task line and the one button that
    /// adds it. Gone once the Added line is under the answer.
    private func todoistProposalRow(_ proposal: TodoistProposal, answerID: UUID) -> some View {
        let adding = viewModel.todoistAddsInFlight.contains(proposal.id)
        return HStack(spacing: House.Spacing.xs) {
            Image(systemName: "plus.circle")
                .font(AQDesign.TypeToken.metadata)
                .foregroundStyle(AQDesign.ColorToken.textTertiary)
                .frame(width: House.Control.keyCap)
            Text(proposal.line)
                .font(AQDesign.TypeToken.metadata)
                .foregroundStyle(AQDesign.ColorToken.textSecondary)
                .lineLimit(2)
            Button(adding ? "Adding…" : "Add to OpenBoard") {
                Task { await viewModel.addProposedTodoist(proposal, answerID: answerID) }
            }
            .controlSize(.small)
            .disabled(adding || viewModel.harnessScripts == nil)
            .help("Adds this card to OpenBoard")
        }
        .frame(maxWidth: House.Layout.quickAIAnswerMaxWidth, alignment: .leading)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Proposed OpenBoard task: \(proposal.line)")
    }

    /// A solo event the model proposed: the event line and the one button
    /// that adds it (Return does the same). Gone once the Added line is
    /// under the answer.
    private func eventCreateProposalRow(_ proposal: EventCreateProposal, answerID: UUID) -> some View {
        let adding = viewModel.eventAddsInFlight.contains(proposal.id)
        return HStack(spacing: House.Spacing.xs) {
            Image(systemName: "calendar.badge.plus")
                .font(AQDesign.TypeToken.metadata)
                .foregroundStyle(AQDesign.ColorToken.textTertiary)
                .frame(width: House.Control.keyCap)
            Text(proposal.line)
                .font(AQDesign.TypeToken.metadata)
                .foregroundStyle(AQDesign.ColorToken.textSecondary)
                .lineLimit(2)
            Button(adding ? "Adding…" : "Add to Calendar") {
                Task { await viewModel.addProposedEvent(proposal, answerID: answerID) }
            }
            .controlSize(.small)
            .disabled(adding || viewModel.harnessScripts == nil)
            .help("Adds this event to your work calendar")
        }
        .frame(maxWidth: House.Layout.quickAIAnswerMaxWidth, alignment: .leading)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Proposed calendar event: \(proposal.line)")
    }

    /// A Slack message the model proposed: the message line and the one
    /// button that saves it as a draft (Return does the same). Gone once the
    /// Drafted line is under the answer. Nothing here sends.
    private func slackDraftProposalRow(_ proposal: SlackDraftProposal, answerID: UUID) -> some View {
        let adding = viewModel.slackDraftAddsInFlight.contains(proposal.id)
        return HStack(spacing: House.Spacing.xs) {
            Image(systemName: "plus.bubble")
                .font(AQDesign.TypeToken.metadata)
                .foregroundStyle(AQDesign.ColorToken.textTertiary)
                .frame(width: House.Control.keyCap)
            Text(proposal.line)
                .font(AQDesign.TypeToken.metadata)
                .foregroundStyle(AQDesign.ColorToken.textSecondary)
                .lineLimit(2)
            Button(adding ? "Drafting…" : "Draft to Slack") {
                Task { await viewModel.addProposedSlackDraft(proposal, answerID: answerID) }
            }
            .controlSize(.small)
            .disabled(adding || viewModel.harnessScripts == nil)
            .help("Saves this message as a draft in Slack; nothing is sent")
        }
        .frame(maxWidth: House.Layout.quickAIAnswerMaxWidth, alignment: .leading)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Proposed Slack draft: \(proposal.line)")
    }

    /// A change the model proposed: what changes and the one button that
    /// makes it (Return does the same). Gone once the Done line is under
    /// the answer.
    private func changeProposalRow(_ change: ChangeProposal, answerID: UUID) -> some View {
        let working = viewModel.changesInFlight.contains(change.id)
        return HStack(spacing: House.Spacing.xs) {
            Image(systemName: "arrow.right.circle")
                .font(AQDesign.TypeToken.metadata)
                .foregroundStyle(AQDesign.ColorToken.textTertiary)
                .frame(width: House.Control.keyCap)
            Text(change.line)
                .font(AQDesign.TypeToken.metadata)
                .foregroundStyle(AQDesign.ColorToken.textSecondary)
                .lineLimit(2)
            Button(working ? "Working…" : change.actionLabel) {
                Task { await viewModel.applyProposedChange(change, answerID: answerID) }
            }
            .controlSize(.small)
            .disabled(working || viewModel.harnessScripts == nil)
            .help("Makes this change; ⌘Z on an empty field puts it back")
        }
        .frame(maxWidth: House.Layout.quickAIAnswerMaxWidth, alignment: .leading)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Proposed change: \(change.line)")
    }

    /// The lines of the ask in flight: an explicit web search, then each
    /// tool call as it finishes. Grouped as a finished answer groups them,
    /// so nothing moves when the answer lands.
    @ViewBuilder
    private var liveToolLines: some View {
        let lines = (viewModel.webSearchNote.map {
            [ToolActivitySummary.Line(text: $0, symbol: "globe", name: "web")]
        } ?? []) + viewModel.liveToolRecords.map(\.activityLine)
        if !lines.isEmpty {
            toolLineGroup(lines)
                .id(Self.webSearchNoteID)
        }
    }

    /// Consecutive tool lines, closer together than the turns around them.
    /// Two or more that went well fold into one activity line; a failure or
    /// a pending approval is drawn outside it, never inside.
    private func toolLineGroup(_ lines: [ToolActivitySummary.Line]) -> some View {
        let summary = ToolActivitySummary.summarize(lines)
        return VStack(alignment: .leading, spacing: House.Spacing.xs) {
            if let headline = summary.headline {
                ToolActivityGroup(headline: headline, lines: summary.folded) { line in
                    toolLine(line.text, symbol: line.symbol)
                }
            } else {
                ForEach(Array(summary.folded.enumerated()), id: \.offset) { _, line in
                    toolLine(line.text, symbol: line.symbol)
                }
            }
            ForEach(Array(summary.exposed.enumerated()), id: \.offset) { _, line in
                toolLine(line.text, symbol: line.symbol)
            }
        }
    }

    /// Sources listed under an answer before the rest are left to `⌘K` ›
    /// Open Source.
    static let listedSourceLimit = 5

    /// The answer's sources: a quiet list under the prose, one row each
    /// (the title or file, then its day). A row with a local file opens it
    /// on click, as `⌘K` › Open Source (`⌘O`) does.
    private func sourceList(_ sources: [ChatSource]) -> some View {
        VStack(alignment: .leading, spacing: House.Spacing.xxs) {
            ForEach(sources.prefix(Self.listedSourceLimit)) { source in
                sourceRow(source)
            }
            if sources.count > Self.listedSourceLimit {
                Text("\(sources.count - Self.listedSourceLimit) more in \(viewModel.shortcutLabel(for: .commandPalette)) › Open Source")
                    .font(AQDesign.TypeToken.metadata)
                    .foregroundStyle(AQDesign.ColorToken.textTertiary)
                    .padding(.leading, House.Control.keyCap + House.Spacing.xs)
            }
        }
        .frame(maxWidth: House.Layout.quickAIAnswerMaxWidth, alignment: .leading)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Sources")
    }

    @ViewBuilder
    private func sourceRow(_ source: ChatSource) -> some View {
        let label = HStack(spacing: House.Spacing.xs) {
            // The tool lines' glyph column, so every line's text starts at
            // one edge.
            Image(systemName: "doc.text")
                .font(AQDesign.TypeToken.metadata)
                .foregroundStyle(AQDesign.ColorToken.textTertiary)
                .frame(width: House.Control.keyCap)
            Text(source.title)
                .font(AQDesign.TypeToken.metadata)
                .foregroundStyle(AQDesign.ColorToken.textSecondary)
                .lineLimit(1)
                .truncationMode(.middle)
            if let day = source.shownDay {
                Text(day)
                    .font(AQDesign.TypeToken.metadata)
                    .foregroundStyle(AQDesign.ColorToken.textTertiary)
                    .lineLimit(1)
                    .fixedSize()
            }
        }
        .frame(minHeight: House.Control.keyCap)
        .contentShape(Rectangle())
        if let path = source.path, viewModel.fileOpener != nil {
            Button {
                viewModel.requestOpenSource(source)
            } label: {
                label
            }
            .buttonStyle(.plain)
            .help("Open \(path)")
            .accessibilityLabel("Source: \(source.title)\(source.shownDay.map { ", \($0)" } ?? "")")
            .accessibilityHint("Opens the file")
        } else {
            label
                .accessibilityElement(children: .combine)
                .accessibilityLabel("Source: \(source.title)\(source.shownDay.map { ", \($0)" } ?? "")")
        }
    }

    /// A user turn: a pill on the right in secondary ink one step below
    /// the answer prose, wrapping left-aligned inside it. No "You" label.
    private func userPill(
        _ state: MessageCollapseState,
        showsShortcut: Bool = false,
        findRanges: [TextRange] = [],
        findCurrent: FindHit? = nil,
        toggle: (() -> Void)?
    ) -> some View {
        HStack(spacing: 0) {
            Spacer(minLength: 0)
            CollapsibleMessageText(
                state: state,
                showsShortcut: showsShortcut,
                plainTextFont: AQDesign.TypeToken.body,
                fillsWidth: false,
                findRanges: findRanges,
                findCurrent: findCurrent?.range
            ) {
                toggle?()
            }
            .overlay(alignment: .topLeading) {
                if let findCurrent, let onFindHitOffset {
                    GeometryReader { proxy in
                        FindHitMarker(
                            rect: FindHitGeometry.plainRect(
                                text: state.displayedText,
                                font: NSFont.systemFont(ofSize: House.TypeToken.Size.bodySmall),
                                range: findCurrent.range,
                                width: proxy.size.width
                            ),
                            space: Self.turnSpace(findCurrent.messageID)
                        ) { offset in
                            onFindHitOffset(findCurrent, offset)
                        }
                    }
                }
            }
            .foregroundStyle(AQDesign.ColorToken.textPrimary)
            .multilineTextAlignment(.leading)
            .padding(.horizontal, House.Spacing.md)
            .padding(.vertical, House.Spacing.xs)
            .background(
                RoundedRectangle(cornerRadius: House.Radius.pill, style: .continuous)
                    .fill(AQDesign.ColorToken.chipFill)
            )
            .overlay(
                RoundedRectangle(cornerRadius: House.Radius.pill, style: .continuous)
                    .strokeBorder(AQDesign.ColorToken.divider, lineWidth: AQDesign.hairline)
            )
            .frame(maxWidth: House.Layout.quickAIAnswerMaxWidth - House.Spacing.xxxxl, alignment: .trailing)
        }
        .frame(maxWidth: .infinity, alignment: .trailing)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("You: \(state.text)")
    }

    private func answerProse(
        _ markdown: String,
        isStreaming: Bool,
        instanceID: String,
        messageID: UUID? = nil
    ) -> some View {
        let current = messageID.flatMap { find?.current(in: $0) }
        return MarkdownTextView(
            markdown: markdown,
            isStreaming: isStreaming,
            scrolls: false,
            instanceID: instanceID,
            findRanges: messageID.flatMap { find?.segmentRanges(in: $0) } ?? [:],
            findCurrent: current.flatMap { hit in
                guard case .segment(let segment) = hit.part else { return nil }
                return SegmentFindHit(segment: segment, range: hit.range)
            },
            findSpace: messageID.map(Self.turnSpace),
            onFindCurrentOffset: current.flatMap { hit in
                onFindHitOffset.map { report in { offset in report(hit, offset) } }
            }
        )
        .frame(maxWidth: House.Layout.quickAIAnswerMaxWidth, alignment: .leading)
    }

    /// The model is working and nothing has landed yet: the breathing dots,
    /// or the globe when the status is a web search, and the status text.
    /// A memory or skill call keeps the dots while it runs; its
    /// line, with its own glyph, lands when it finishes.
    private var statusLine: some View {
        let status = viewModel.streamingStatus ?? "Thinking…"
        let isWebSearch = status.hasPrefix("Search web") || status.hasPrefix("Searching the web")
        // A slow tool (the plate takes about 15 s) counts its seconds, so
        // the wait never reads as a frozen surface.
        return TimelineView(.periodic(from: statusSince, by: 1)) { context in
            toolLine(
                status + Self.elapsedSuffix(since: statusSince, now: context.date),
                symbol: isWebSearch ? "globe" : nil
            )
        }
    }

    /// Seconds a status has shown, once it has shown long enough to matter.
    nonisolated static let elapsedShownAfter: TimeInterval = 3

    nonisolated static func elapsedSuffix(since start: Date, now: Date) -> String {
        let seconds = Int(now.timeIntervalSince(start))
        return seconds >= Int(elapsedShownAfter) ? " \(seconds) s" : ""
    }

    /// One quiet line: a glyph (or the thinking dots) and tertiary text.
    /// The glyph sits in a fixed column, so the text of consecutive lines
    /// starts at one edge whatever the symbol's width.
    private func toolLine(_ text: String, symbol: String?) -> some View {
        HStack(spacing: House.Spacing.xs) {
            if let symbol {
                Image(systemName: symbol)
                    .font(AQDesign.TypeToken.body)
                    .foregroundStyle(AQDesign.ColorToken.textTertiary)
                    .frame(width: House.Control.keyCap)
            } else {
                ThinkingIndicator()
            }
            Text(text)
                .font(AQDesign.TypeToken.body)
                .foregroundStyle(AQDesign.ColorToken.textTertiary)
                .lineLimit(1)
                .truncationMode(.tail)
        }
        .frame(minHeight: House.Control.keyCap)
        .accessibilityElement(children: .combine)
    }

    private func scrollToEnd() {
        threadPosition.scrollTo(edge: .bottom)
    }

    /// Sizes the empty space under the thread's last turn: the view's height
    /// less the turn's own, so the question can sit at the top with nothing to
    /// scroll while its answer is short, and none once the answer is taller
    /// than the view. Measured from the content's height less the space
    /// already reserved; the whole view until the question has been laid out.
    private func updateReservedHeight() {
        var room: CGFloat = 0
        if let id = anchoredTurnID, id == lastUserMessageID, !turnGeometry.roomReleased {
            let view = threadGeometry.visibleHeight
            let ends = [turnGeometry.endTop, turnGeometry.answerEnd.map { $0 + House.Spacing.md }].compactMap { $0 }
            if let top = turnGeometry.tops[id], let end = ends.max() {
                let space = view - (end - top) - House.Spacing.md
                // The launcher's surface grows first; the hold comes only
                // once it cannot grow any further.
                viewModel.noteQuickAIRoom(space, visibleHeight: view)
                room = max(0, space)
            } else {
                room = view
            }
        }
        // The room shrinks in steps and can stop a fraction of a point above
        // zero, where every check for "used up" would miss it.
        if room < 1 { room = 0 }
        if abs(room - reservedHeight) > 0.5 || (room == 0 && reservedHeight != 0) { reservedHeight = room }
    }

    /// A long answer is read from its start (2026-11-17): once the newest
    /// answer outgrows the view, its question stays at the top and the
    /// thread stops following the end, so a fast stream does not race the
    /// view past what the reader has read. "↓ Latest" (or ⌘↓) goes to the
    /// end and follows it again.
    private func holdAtQuestion(_ id: UUID) {
        // The room is gone for good: an answer that outgrew the view only
        // grows, so no room is reserved under this turn again.
        turnGeometry.roomReleased = true
        viewModel.holdThreadAtNewestQuestion()
        turnGeometry.anchoring = id
        scrollToQuestion(id, animated: false)
    }

    /// A hold seen while the lazy stack still over-estimated a short answer
    /// (under load it can): once the answer has finished and the view rests
    /// at the end with nothing below, there is nothing to hold for, so the
    /// thread follows the newest text again and Latest goes away.
    private func releaseHoldAtEnd() {
        guard turnGeometry.roomReleased, turnGeometry.anchoring != nil,
              !viewModel.isStreaming, !viewModel.isThreadFollowingBottom,
              scrollPhase == .idle,
              threadGeometry.contentHeight > 0,
              threadGeometry.distanceFromBottom <= QuickViewModel.threadFollowThreshold
        else { return }
        turnGeometry.anchoring = nil
        viewModel.followThreadBottom()
    }

    /// Holds the question once the room under it is used up and there is
    /// text below the view: checked on every scroll report as well as when
    /// the room runs out, since under load either can be seen first.
    private func holdIfOutgrown() {
        // Once per answer: after the hold, Latest is the reader's way down.
        // Streaming or not: an answer can finish before its room is seen to
        // run out. A new question's first frames are excluded by needing
        // the answer measured (its end) or text on screen.
        guard !turnGeometry.roomReleased,
              !viewModel.canGrowQuickAI,
              viewModel.isThreadFollowingBottom,
              let id = turnGeometry.anchoring, id == anchoredTurnID, id == lastUserMessageID,
              reservedHeight == 0,
              turnGeometry.answerEnd != nil || !viewModel.output.isEmpty,
              threadGeometry.distanceFromBottom > QuickViewModel.threadFollowThreshold
        else { return }
        holdAtQuestion(id)
    }

    /// The newest answer's bottom, for the room under its question. Only
    /// while that question is the one held at the top.
    private func noteAnswerEnd(_ bottom: CGFloat) {
        guard anchoredTurnID != nil, anchoredTurnID == lastUserMessageID else { return }
        turnGeometry.answerEnd = bottom
        updateReservedHeight()
    }

    /// Watches for a new question and for another chat. Its own modifier so
    /// the thread's `body` stays cheap to type-check.
    private struct NewTurnAnchor: ViewModifier {
        let lastUserMessageID: UUID?
        let conversationID: UUID?
        let reservedHeight: CGFloat
        let roomUsedUp: () -> Void
        let questionChanged: (UUID?, UUID?) -> Void
        let conversationChanged: () -> Void

        func body(content: Content) -> some View {
            content
                .onChange(of: lastUserMessageID) { old, new in questionChanged(old, new) }
                .onChange(of: conversationID) { _, _ in conversationChanged() }
                // The answer just outgrew the room under its question: from
                // here the question stays at the top and the end is the
                // reader's to scroll to.
                .onChange(of: reservedHeight == 0) { _, none in if none { roomUsedUp() } }
        }
    }

    /// Opening a chat changes the last question too; a question asked in the
    /// chat that is open (or the first of a new one) is sent to the top.
    private func questionChanged(_ old: UUID?, _ new: UUID?) {
        let conversationID = viewModel.currentConversation?.id
        defer { knownConversationID = conversationID }
        guard let new else { return }
        let asked = old != nil ? conversationID == knownConversationID : viewModel.conversationMessages.count <= 2
        if asked { anchorNewTurn(new) }
    }

    /// Sends the new question to the top of the view in one 0.2 s ease-out
    /// (no animation under Reduce Motion). The reader's own scroll or key
    /// takes over from the animation at once.
    private func anchorNewTurn(_ id: UUID) {
        turnGeometry.restoring = nil
        anchoredTurnID = id
        turnGeometry.endTop = nil
        turnGeometry.answerEnd = nil
        turnGeometry.roomReleased = false
        updateReservedHeight()
        // Held until the reader moves the view or the answer outgrows the
        // room: lazy layout re-estimates the heights above and below the
        // question as it lays out, and each change must keep it at the top.
        turnGeometry.anchoring = id
        scrollToQuestion(id)
    }

    // MARK: - Opening a chat

    /// A chat with a few turns, opened from elsewhere, is held back until it
    /// has landed; a new chat or its first turns never are.
    fileprivate nonisolated static let heldMinimumMessages = 3

    private var isHoldingChat: Bool {
        ThreadReveal.isHolding(current: viewModel.currentConversation?.id, revealed: revealedChatID, messageCount: viewModel.conversationMessages.count)
    }

    /// Another chat is on the thread: send the view where that chat was left
    /// (or to its end) and keep it hidden until it has landed.
    private func openedConversation() {
        // The first question of a new chat starts that chat: it is a new
        // turn, held at the top like any other, not a chat being opened.
        if viewModel.isStreaming, viewModel.conversationMessages.count <= 2, let id = lastUserMessageID {
            knownConversationID = viewModel.currentConversation?.id
            revealedChatID = knownConversationID
            if anchoredTurnID != id { anchorNewTurn(id) }
            return
        }
        anchoredTurnID = nil
        turnGeometry.anchoring = nil
        updateReservedHeight()
        knownConversationID = viewModel.currentConversation?.id
        let savedSpot = knownConversationID.flatMap { viewModel.takeOpeningAnchor(for: $0) }
        revealTask?.cancel()
        turnGeometry.restoring = nil
        guard isHoldingChat, knownConversationID != nil else {
            // Not held: this chat is already shown, so its later turns must
            // not be taken for a chat being opened. A short chat with a saved
            // spot still opens there: the model has stopped following the end.
            revealedChatID = knownConversationID
            if let anchor = savedSpot {
                viewModel.isThreadFollowingBottom = false
                turnGeometry.restoring = anchor
                restoreAnchor()
            }
            return
        }
        if let anchor = savedSpot {
            // The previous chat's last report can flip the flag back before
            // this runs; the spot it was opened at is the truth.
            viewModel.isThreadFollowingBottom = false
            turnGeometry.restoring = anchor
            restoreAnchor()
        } else {
            scrollToEnd()
        }
        revealTask = Task {
            try? await Task.sleep(for: Self.revealTimeout)
            guard !Task.isCancelled else { return }
            revealChat()
        }
    }

    private func revealChat() {
        revealTask?.cancel()
        turnGeometry.restoring = nil
        revealedChatID = viewModel.currentConversation?.id
    }

    /// Scrolls to the open chat's saved anchor. Asked again as the lazy
    /// stack lays out, until the view has landed.
    private func restoreAnchor() {
        guard let anchor = turnGeometry.restoring else { return }
        if let top = turnGeometry.tops[anchor.messageID] {
            let target = anchor.scrollTop(messageTop: top, maximumTop: .greatestFiniteMagnitude)
            performScroll { threadPosition.scrollTo(y: target) }
        } else {
            performScroll { threadPosition.scrollTo(id: anchor.messageID, anchor: .top) }
        }
    }

    /// The held chat is shown once its view sits where it opens.
    private func noteLanding(_ geometry: ThreadGeometry) {
        guard isHoldingChat || turnGeometry.restoring != nil else { return }
        if let anchor = turnGeometry.restoring {
            // A saved spot is never in a thread that fits its view: until
            // the chat outgrows it, the last chat's layout is still showing.
            guard !geometry.fitsView, let top = turnGeometry.tops[anchor.messageID],
                  abs(geometry.top - anchor.scrollTop(messageTop: top, maximumTop: geometry.maximumTop)) < 1 else { return }
            // The saved spot is the reader's own: judged where it landed.
            viewModel.threadDidScroll(distanceFromBottom: geometry.distanceFromBottom)
            revealChat()
        } else if viewModel.isThreadFollowingBottom, geometry.contentHeight > 0,
                  geometry.distanceFromBottom <= QuickViewModel.threadFollowThreshold {
            revealChat()
        }
    }

    /// Remembers where the reader left this chat: the message at the top of
    /// the view and the offset into it, or nothing at the bottom.
    private func recordAnchor(_ geometry: ThreadGeometry) {
        guard !isHoldingChat, turnGeometry.restoring == nil,
              let id = viewModel.currentConversation?.id, id == knownConversationID,
              !viewModel.conversationMessages.isEmpty, geometry.visibleHeight > 0 else { return }
        if geometry.fitsView || geometry.distanceFromBottom <= QuickViewModel.threadFollowThreshold {
            viewModel.threadAnchors.record(nil, for: id)
        } else if let anchor = ThreadScrollAnchor.make(
            viewTop: geometry.top,
            order: viewModel.conversationMessages.map(\.id),
            tops: turnGeometry.tops
        ) {
            viewModel.threadAnchors.record(anchor, for: id)
        }
    }

    private func scrollToQuestion(_ id: UUID, animated: Bool = true) {
        var transaction = Transaction(animation: animated ? ChatMotion.scrollAnimation(reduceMotion: reduceMotion) : nil)
        transaction.disablesAnimations = reduceMotion || !animated
        // A message not laid out yet is only estimated, and a second id
        // scroll to the same place is ignored; once it has a top, scroll to it.
        withTransaction(transaction) {
            if let top = turnGeometry.tops[id] {
                threadPosition.scrollTo(y: top)
            } else {
                // The landing's own anchor, so it is not taken for the
                // animated scroll it finishes.
                threadPosition.scrollTo(id: id, anchor: animated ? .top : .topLeading)
            }
        }
        // An animated scroll moves only on the window's display ticks, and a
        // window that gets none (one off screen, or a busy main thread)
        // leaves the question where the animation began. Once the ease-out
        // should be over, the question is landed without one.
        turnGeometry.landing?.cancel()
        guard animated, !reduceMotion else { return }
        turnGeometry.landing = Task { @MainActor in
            try? await Task.sleep(for: Self.anchorLandingDelay)
            guard !Task.isCancelled, turnGeometry.anchoring == id else { return }
            scrollToQuestion(id, animated: false)
        }
    }

    /// The scroll animation's length and a little more.
    private static let anchorLandingDelay = Duration.seconds(ChatMotion.normal) + .milliseconds(100)

    /// New text keeps the newest line in view only while the reader is at
    /// the bottom, and only once the answer is taller than the view; scrolled
    /// up, or while it still fits under its question, the view stays put.
    private func followBottom() {
        // A question held at the top (a new turn, or a long answer being
        // read from its start) is never pulled away by new text.
        guard viewModel.isThreadFollowingBottom, reservedHeight == 0, turnGeometry.restoring == nil,
              turnGeometry.anchoring == nil else { return }
        scrollToEnd()
        // At the end, a long turn just above the view is no longer drawn and
        // the lazy stack re-estimates it shorter; the view slides up into it,
        // draws it at full height, and is sent down again. That can stop on
        // the way, above the end, with no report left to send it down. Once
        // the moves have stopped, the end is asked for once more: a view
        // already there does not move.
        turnGeometry.settling?.cancel()
        turnGeometry.settling = Task { @MainActor in
            try? await Task.sleep(for: Self.followSettleDelay)
            guard !Task.isCancelled, viewModel.isThreadFollowingBottom, reservedHeight == 0,
                  turnGeometry.restoring == nil, turnGeometry.anchoring == nil else { return }
            scrollToEnd()
        }
    }

    /// How long the follow's moves must have stopped before the end is asked
    /// for once more.
    private static let followSettleDelay = Duration.milliseconds(250)

    private func scroll(to target: QuickViewModel.ThreadScrollRequest.Target) {
        turnGeometry.anchoring = nil
        turnGeometry.restoring = nil
        let geometry = threadGeometry
        var findTarget: CGFloat?
        if case .messageOffset(let id, let offset) = target {
            if let top = turnGeometry.tops[id] {
                findTarget = geometry.findScrollTop(hitAt: top + offset)
                turnGeometry.pending = nil
            } else {
                // Not laid out yet: bring its head in first; once it is laid
                // out, `performPendingFindScroll` puts the hit in place.
                turnGeometry.pending = (id, offset)
            }
        }
        let move = {
            switch target {
            case .messageTop(let id): threadPosition.scrollTo(id: id, anchor: .top)
            case .messageOffset(let id, _):
                if let findTarget {
                    threadPosition.scrollTo(y: findTarget)
                } else {
                    threadPosition.scrollTo(id: id, anchor: .top)
                }
            case .top: threadPosition.scrollTo(edge: .top)
            case .bottom: threadPosition.scrollTo(edge: .bottom)
            case .pageUp: threadPosition.scrollTo(y: max(0, geometry.top - geometry.page))
            case .pageDown: threadPosition.scrollTo(y: min(geometry.maximumTop, geometry.top + geometry.page))
            }
        }
        performScroll(move)
    }

    /// A find scroll that waited for its message: the message is laid out
    /// now, so the hit goes a third of the way down the view.
    private func performPendingFindScroll(for id: UUID) {
        guard let pending = turnGeometry.pending, pending.id == id, let top = turnGeometry.tops[id] else { return }
        turnGeometry.pending = nil
        let target = threadGeometry.findScrollTop(hitAt: top + pending.offset)
        performScroll { threadPosition.scrollTo(y: target) }
    }

    /// Keyboard and find navigation land directly at the requested position.
    /// A pending animated scroll can be lost while the native editor owns
    /// focus. Immediate transactions also honor Reduce Motion; following a
    /// live answer remains on its separate path above.
    private func performScroll(_ move: () -> Void) {
        var transaction = Transaction(animation: nil)
        transaction.disablesAnimations = true
        withTransaction(transaction) { move() }
    }

    // MARK: - Thread error

    /// A provider error under the question it failed, in the tool line's
    /// style: the warning glyph and the message in danger ink, then Retry
    /// with its key.
    private func threadErrorLine(_ message: String) -> some View {
        HStack(spacing: House.Spacing.xs) {
            Image(systemName: "exclamationmark.triangle")
                .font(AQDesign.TypeToken.body)
                .foregroundStyle(AQDesign.ColorToken.danger)
                .accessibilityHidden(true)
            Text(message)
                .font(AQDesign.TypeToken.body)
                .foregroundStyle(AQDesign.ColorToken.danger)
                .lineLimit(2)
                .truncationMode(.tail)
            Spacer(minLength: House.Spacing.xs)
            Button {
                viewModel.retryFailedTurn()
            } label: {
                KeyHint(label: "Retry", keys: viewModel.shortcutKeyCaps(for: .regenerate))
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Retry")
            .help("Ask this question again (\(viewModel.shortcutLabel(for: .regenerate)))")
        }
        .frame(minHeight: House.Control.keyCap)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Error: \(message)")
    }
}

/// Whether the open chat is held back until it has landed. Only a chat with a
/// few turns, opened from elsewhere, is held; a chat that was shown while it
/// was short stays shown as it grows.
enum ThreadReveal {
    static func isHolding(current: UUID?, revealed: UUID?, messageCount: Int) -> Bool {
        guard let current, messageCount >= QuickAIThread.heldMinimumMessages else { return false }
        return current != revealed
    }
}
