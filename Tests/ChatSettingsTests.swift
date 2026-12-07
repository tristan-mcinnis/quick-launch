// ChatSettingsTests — Settings for chats (v1.5.0 group G3): the Chat card's
// chat defaults, Keep AI Chat on top on the window's own key, the status
// lines for Continue in pi and the tool backends, the history limit, and the
// copy of the "Quick AI and AI Chat" card.

import AppKit
import Foundation
import Testing
@testable import QuickLaunch

@Suite("Settings: Chat card, history limit", .serialized)
@MainActor
struct ChatSettingsTests {

    private func decode(_ json: String) throws -> QuickSettings {
        try JSONDecoder().decode(QuickSettings.self, from: Data(json.utf8))
    }

    private func make(configure: (inout QuickSettings) -> Void = { _ in }) -> QuickViewModel {
        var settings = QuickSettings()
        settings.autoCopy = false
        settings.historyEnabled = true
        configure(&settings)
        return QuickViewModel(settings: settings, service: MockQuickService())
    }

    // MARK: - Chat defaults

    @Test func aNewInstallStartsWithEveryChatDefaultOn() {
        let settings = QuickSettings()
        #expect(settings.newChatTools == Set(ChatToolKind.allCases))
        for tool in ChatToolKind.allCases {
            #expect(settings.isNewChatToolOn(tool), "\(tool.displayName)")
        }
    }

    @Test func anOldBlobSplitsTasksFromMemoryAndKeepsItsWebSearchChoice() throws {
        let off = try decode(#"{"configurationVersion":25,"modelWebSearchEnabled":false}"#)
        #expect(off.newChatTools == [.memory, .tasks, .skills, .files, .calendar, .slack, .mail, .float], "the new tools start on")
        #expect(off.newChatMemoryEnabled)
        #expect(off.newChatTasksEnabled)
        let memoryOff = try decode(#"{"configurationVersion":25,"newChatMemoryEnabled":false}"#)
        #expect(!memoryOff.newChatMemoryEnabled)
        #expect(!memoryOff.newChatTasksEnabled, "the split preserves the old read scope")
        let bare = try decode(#"{"autoCopy":false}"#)
        #expect(bare.newChatTools == Set(ChatToolKind.allCases))
    }

    @Test func webSearchIsTheOneWebSearchSetting() throws {
        var settings = QuickSettings()
        settings.setNewChatTool(.web, on: false)
        #expect(settings.modelWebSearchEnabled == false, "one source of truth")
        settings.modelWebSearchEnabled = true
        #expect(settings.isNewChatToolOn(.web))

        settings.setNewChatTool(.memory, on: false)
        settings.setNewChatTool(.tasks, on: false)
        settings.setNewChatTool(.skills, on: false)
        settings.setNewChatTool(.files, on: false)
        settings.setNewChatTool(.calendar, on: false)
        settings.setNewChatTool(.slack, on: false)
        settings.setNewChatTool(.mail, on: false)
        settings.setNewChatTool(.float, on: false)
        let back = try JSONDecoder().decode(QuickSettings.self, from: JSONEncoder().encode(settings))
        #expect(back.newChatTools == [.web])
        #expect(back.newChatFilesEnabled == false)
        #expect(back.newChatCalendarEnabled == false)
        #expect(back.newChatSlackEnabled == false)
        #expect(back.newChatMailEnabled == false)
        #expect(back.newChatFloatEnabled == false)
        #expect(back.newChatMemoryEnabled == false)
        #expect(back.newChatTasksEnabled == false)
        #expect(back.newChatSkillsEnabled == false)
    }

    @Test func aNewChatStartsOnTheChatDefaults() {
        let vm = make {
            $0.newChatSkillsEnabled = false
            $0.modelWebSearchEnabled = false
            $0.newChatFilesEnabled = false
            $0.newChatCalendarEnabled = false
            $0.newChatSlackEnabled = false
            $0.newChatMailEnabled = false
            $0.newChatFloatEnabled = false
        }
        #expect(vm.chatTools == [.memory, .tasks])
        #expect(vm.chatToolsSummary == "Memory, Tasks on")
        // The switch changes the next chat; a chat's own choice still wins.
        vm.settings.newChatSkillsEnabled = true
        #expect(vm.chatTools == [.memory, .tasks, .skills])
        vm.toggleChatTool(.memory)
        #expect(vm.chatTools == [.tasks, .skills])
    }

    @Test func theModelIsOfferedOnlyTheChatDefaults() throws {
        let (skills, root) = try TemporarySkills.make()
        defer { try? FileManager.default.removeItem(at: root) }
        var settings = QuickSettings()
        settings.newChatMemoryEnabled = false
        settings.newChatTasksEnabled = false
        settings.modelWebSearchEnabled = true
        let vm = QuickViewModel(
            settings: settings,
            webSearchService: GatedWebSearchService(result: "")
        )
        vm.memoryService = FakeMemory()
        vm.skillLibrary = skills
        let provider = try #require(settings.providers.first { $0.kind == .openAICompatible })
        let service = try #require(vm.makeService(provider: provider, model: "deepseek-flash") as? OpenAICompatibleService)
        #expect(service.offeredToolNames == ["read_skill", "search_web"])
    }

    @Test func theAssistantEditorAndTheChatCardUseOneName() {
        #expect(QuickViewModel.toolSummary(nil) == "Chat defaults")
        #expect(ChatSettingsView.defaultsNote.hasPrefix("Chat defaults"))
        #expect(SavedPromptsEditor.toolsDetail.contains("Chat defaults"))
        #expect(SavedPromptsEditor.toolsDetail.contains("General \u{203A} Chat"))
        #expect(ChatSettingsView.detail(for: .web).contains("Translator"))
    }

    // MARK: - Keep AI Chat on top

    private func windowModel() -> (AIChatWindowModel, FakeAIChatWindow, UserDefaults) {
        let defaults = makeUserDefaults()
        let model = AIChatWindowModel(chat: QuickViewModel(service: MockQuickService()), defaults: defaults)
        let fake = FakeAIChatWindow()
        model.window = fake
        return (model, fake, defaults)
    }

    /// Waits for `condition`, loudly. A silent give-up left the assertion
    /// after the call reporting the symptom instead of the wait.
    private func waitUntil(
        timeout: Duration = .seconds(15),
        _ condition: () -> Bool
    ) async {
        let deadline = ContinuousClock.now + timeout
        while ContinuousClock.now < deadline {
            if condition() { return }
            try? await Task.sleep(for: .milliseconds(5))
        }
        if condition() { return }
        Issue.record("the settings wait timed out after \(timeout)")
    }

    @Test func keepAIChatOnTopFromSettingsReachesTheOpenWindow() async {
        let (model, fake, defaults) = windowModel()
        #expect(!model.isAlwaysOnTop)
        // What the Settings switch does: write the window's own key.
        defaults.set(true, forKey: AIChatWindowModel.alwaysOnTopDefaultsKey)
        await waitUntil { model.isAlwaysOnTop }
        #expect(model.isAlwaysOnTop)
        #expect(fake.onTop == [true])

        defaults.set(false, forKey: AIChatWindowModel.alwaysOnTopDefaultsKey)
        await waitUntil { !model.isAlwaysOnTop }
        #expect(!model.isAlwaysOnTop)
        #expect(fake.onTop == [true, false])
    }

    @Test func theWindowsOwnToggleWritesTheKeySettingsReads() async {
        let (model, fake, defaults) = windowModel()
        model.isAlwaysOnTop = true
        #expect(defaults.bool(forKey: AIChatWindowModel.alwaysOnTopDefaultsKey))
        // The write's own change notification reads back the same value.
        try? await Task.sleep(for: .milliseconds(50))
        #expect(model.isAlwaysOnTop)
        #expect(fake.onTop == [true], "no second call to the window")
        model.syncAlwaysOnTopFromDefaults()
        #expect(fake.onTop == [true])
    }

    // MARK: - Status lines

    private func probe(found: Set<String>, ghostty: Bool) -> ChatBackendProbe {
        ChatBackendProbe(
            resolve: { name in found.contains(name) ? URL(fileURLWithPath: "/opt/homebrew/bin/\(name)") : nil },
            applicationURL: { _ in ghostty ? URL(fileURLWithPath: "/Applications/Ghostty.app") : nil }
        )
    }

    @Test func everythingFoundIsReady() async {
        let status = await probe(found: ["tmux", "pi", "recall"], ghostty: true).probe()
        #expect(status == ChatBackendStatus(tmuxFound: true, piFound: true, ghosttyFound: true, recallFound: true))
        #expect(status.piLevel == .ready)
        #expect(status.piLine == "tmux, pi and Ghostty found.")
        #expect(status.toolsLevel == .ready)
        #expect(status.toolsLine == "recall found.")
    }

    @Test func missingProgramsAreNamed() async {
        let status = await probe(found: ["tmux"], ghostty: false).probe()
        #expect(status.piLevel == .missing)
        #expect(status.piLine == "pi and Ghostty not found. Continue in pi needs tmux and pi.")
        #expect(status.toolsLevel == .missing)
        #expect(status.toolsLine == "recall not found, so Memory cannot run.")
    }

    @Test func onlyGhosttyMissingIsPartlyReady() async {
        let status = await probe(found: ["tmux", "pi"], ghostty: false).probe()
        #expect(status.piLevel == .partial)
        #expect(status.piLine == "Ghostty not found. pi still starts in tmux.")
        #expect(status.toolsLevel == .missing)
    }

    actor FixedProbe: ChatBackendProbing {
        let status: ChatBackendStatus
        var count = 0
        init(_ status: ChatBackendStatus) { self.status = status }
        func probe() async -> ChatBackendStatus { count += 1; return status }
    }

    @Test func settingsKeepsTheProbesAnswer() async {
        let vm = make()
        await vm.refreshChatBackendStatus()
        #expect(vm.chatBackendStatus == nil, "no probe, no lookups")

        let status = ChatBackendStatus(
            tmuxFound: true, piFound: false, ghosttyFound: true, recallFound: true
        )
        let fixed = FixedProbe(status)
        vm.chatBackendProbe = fixed
        await vm.refreshChatBackendStatus()
        #expect(vm.chatBackendStatus == status)
        #expect(await fixed.count == 1)
    }

    @Test func aMacWithoutRecallIsNotOfferedMemoryTools() {
        let vm = make()
        vm.memoryService = FakeMemory()
        vm.dropMissingChatBackends(ChatBackendStatus(
            tmuxFound: false, piFound: false, ghosttyFound: false, recallFound: true
        ))
        #expect(vm.isChatToolAvailable(.memory), "recall found: Memory stays")

        vm.dropMissingChatBackends(ChatBackendStatus(
            tmuxFound: false, piFound: false, ghosttyFound: false, recallFound: false
        ))
        #expect(!vm.isChatToolAvailable(.memory))
        #expect(!vm.isChatToolAvailable(.tasks))
    }

    // MARK: - History limit

    @Test func aNewInstallKeeps100ChatsAndAStoredLimitIsKept() throws {
        #expect(QuickSettings().historyLimit == 100)
        #expect(QuickHistoryStore.defaultLimit == 100)
        #expect(try decode(#"{"autoCopy":false}"#).historyLimit == 100, "a missing key is the new default")
        #expect(try decode(#"{"historyLimit":20}"#).historyLimit == 20, "the old default, stored, is kept")
        #expect(try decode(#"{"historyLimit":200}"#).historyLimit == 200)
    }

    // MARK: - Copy

    @Test func theQuickAICardNamesBothWindowsAndTellsTheTruthAboutTab() {
        #expect(QuickAISettingsView.title == "Quick AI and AI Chat")
        #expect(QuickAIPrimaryAction.pasteToActiveApp.detail
            == "In Quick AI, Return pastes the answer into the app behind. AI Chat always copies.")
        #expect(QuickAIPrimaryAction.copyToClipboard.detail.contains("AI Chat"))
        #expect(QuickAISettingsView.tabShortcutDetail.contains("math and conversions answer in place"))
        let copy = [
            QuickAISettingsView.title,
            QuickAISettingsView.tabShortcutDetail,
            QuickAIPrimaryAction.pasteToActiveApp.detail,
            QuickAIPrimaryAction.copyToClipboard.detail,
            ChatSettingsView.defaultsNote,
            SavedPromptsEditor.toolsDetail,
        ]
        for line in copy { #expect(!line.contains("\u{2014}"), "no em dash: \(line)") }
    }
}
