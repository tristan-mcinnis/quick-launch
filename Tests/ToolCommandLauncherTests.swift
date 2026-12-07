import Foundation
import Testing
@testable import QuickLaunch

/// The tool commands as launcher autocomplete rows: typing `/` in root
/// search lists them above the saved prompts, Tab completes, and Return on
/// a bare name runs the command through the chat pipeline (which is covered
/// by ChatToolsViewModelTests).
@Suite("Tool commands in root search", .serialized)
@MainActor
struct ToolCommandLauncherTests {
    private func makeVM() -> QuickViewModel {
        var settings = QuickSettings()
        settings.autoCopy = false
        settings.historyEnabled = false
        return QuickViewModel(settings: settings, service: MockQuickService())
    }

    @Test func slashListsEveryToolCommandAndNamesNarrowByPrefix() {
        let vm = makeVM()
        vm.input = "/"
        #expect(vm.toolCommandMatches.map(\.name) == [
            "calendar", "cancel", "draft", "event", "float", "mail", "memory", "move", "plate", "slack", "todo",
        ])
        vm.input = "/cal"
        #expect(vm.toolCommandMatches.map(\.name) == ["calendar"])
        vm.input = "/calendar now"
        #expect(vm.toolCommandMatches.isEmpty, "a settled command with arguments is not an autocomplete row")
        vm.input = "calendar"
        #expect(vm.toolCommandMatches.isEmpty)
        vm.input = "/nope"
        #expect(vm.toolCommandMatches.isEmpty)
    }

    @Test func completingAToolCommandLeavesRoomForArguments() {
        let vm = makeVM()
        vm.input = "/cal"
        vm.complete(toolCommand: ChatToolCommand.all.first { $0.name == "calendar" }!)
        #expect(vm.input == "/calendar ")
    }

    @Test func tabCompletesAToolCommandBeforeASavedPrompt() {
        let vm = makeVM()
        vm.input = "/cal"
        vm.completeFirstToolCommand()
        #expect(vm.input == "/calendar ")
    }

    @Test func returnOnABareToolNameRunsItNotTheModelAsText() {
        let vm = makeVM()
        vm.input = "/cal"
        #expect(vm.classifySubmit() == .toolCommandCompletion)
        vm.input = "/calendar"
        #expect(vm.classifySubmit() == .toolCommandCompletion)
        // A saved prompt alias that is not a tool name keeps its own route.
        vm.input = "/tldr"
        #expect(vm.classifySubmit() != .toolCommandCompletion)
    }

    @Test func theFooterOffersCompleteAndRunForAToolCommand() {
        let vm = makeVM()
        vm.input = "/cal"
        let labels = vm.footerHints.map(\.label)
        #expect(labels == ["Complete", "Run"])
    }
}
