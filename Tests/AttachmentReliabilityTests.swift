import Testing
import Foundation
import HouseChatCore
@testable import QuickLaunch

@Suite("Attachment reliability regressions", .serialized)
@MainActor
struct AttachmentReliabilityTests {
    private final class StubFilePicker: AttachmentFilePicking {
        let urls: [URL]
        init(_ urls: [URL]) { self.urls = urls }
        func chooseFiles(allowedExtensions: [String]) async -> [URL] { urls }
    }

    private func makeViewModel(
        service: MockQuickService,
        extractor: FakeAttachmentExtractor
    ) -> QuickViewModel {
        var settings = QuickSettings()
        settings.autoCopy = false
        let vm = QuickViewModel(
            settings: settings,
            service: service,
            attachmentExtractor: extractor
        )
        vm.overlayPresenter = RecordingPresenter()
        return vm
    }

    @Test func followUpWithSecondAttachmentKeepsFirstAttachmentInScope() async {
        let service = MockQuickService()
        await service.setResponses([StreamDelta(text: "First answer", finishReason: "stop")])
        let extractor = FakeAttachmentExtractor()
        let fileA = URL(fileURLWithPath: "/tmp/ql-reliability-a.txt")
        let fileB = URL(fileURLWithPath: "/tmp/ql-reliability-b.txt")
        let docA = ExtractedDocument(
            kind: .text,
            kindLabel: "Text file",
            name: "plan.txt",
            sections: [DocumentSection(text: "ALPHA_CONTEXT_DATA")],
            characterCount: 18,
            text: "ALPHA_CONTEXT_DATA"
        )
        let docB = ExtractedDocument(
            kind: .text,
            kindLabel: "Text file",
            name: "notes.txt",
            sections: [DocumentSection(text: "BETA_CONTEXT_DATA")],
            characterCount: 17,
            text: "BETA_CONTEXT_DATA"
        )
        await extractor.set(
            .content(AttachmentContent(
                ref: ChatAttachmentRef(kind: .text, name: "plan.txt", contentHash: "hash-a", path: fileA.path),
                text: "ALPHA_CONTEXT_DATA",
                kindLabel: "Text file",
                extractedDocument: docA
            )),
            for: fileA.lastPathComponent
        )
        await extractor.set(
            .content(AttachmentContent(
                ref: ChatAttachmentRef(kind: .text, name: "notes.txt", contentHash: "hash-b", path: fileB.path),
                text: "BETA_CONTEXT_DATA",
                kindLabel: "Text file",
                extractedDocument: docB
            )),
            for: fileB.lastPathComponent
        )

        let vm = makeViewModel(service: service, extractor: extractor)
        vm.openQuickAI()
        vm.attachmentTray.add(.file(fileA))
        await vm.attachmentTray.waitUntilRead()
        vm.input = "Read this"
        await vm.submit()

        // Turn 2 attaches a second file with a question that has no literal
        // "compare" or "earlier" keyword. Both files must stay in scope.
        await service.setResponses([StreamDelta(text: "Second answer", finishReason: "stop")])
        vm.attachmentTray.add(.file(fileB))
        await vm.attachmentTray.waitUntilRead()
        vm.input = "How does this fit?"
        await vm.submit()

        let sent = await service.lastMessages.map(\.content).joined(separator: "\n")
        #expect(sent.contains("ALPHA_CONTEXT_DATA"), "earlier attachment must stay in scope")
        #expect(sent.contains("BETA_CONTEXT_DATA"), "current attachment must be included")
    }

    @Test func chooseAttachmentFilesUsesSuspendHookInsteadOfHideOverlay() async {
        let service = MockQuickService()
        await service.setResponses([StreamDelta(text: "ok", finishReason: "stop")])
        let extractor = FakeAttachmentExtractor()
        let file = URL(fileURLWithPath: "/tmp/ql-suspend-test.txt")
        await extractor.set(
            .content(AttachmentContent(
                ref: ChatAttachmentRef(kind: .text, name: "ql-suspend-test.txt", contentHash: "h1", path: file.path),
                text: "hello",
                kindLabel: "Text file"
            )),
            for: file.lastPathComponent
        )

        let vm = makeViewModel(service: service, extractor: extractor)
        vm.attachmentFilePicker = StubFilePicker([file])
        var hideCalls = 0
        var suspendCalls = 0
        vm.prepareForExternalAction = { hideCalls += 1 }
        vm.suspendForExternalAction = { suspendCalls += 1 }
        vm.openQuickAI()
        vm.input = "keep my draft"

        await vm.chooseAttachmentFiles()
        await vm.attachmentTray.waitUntilRead()

        #expect(suspendCalls == 1)
        #expect(hideCalls == 0, "file picker must suspend without firing the retention-clear hide path")
        #expect(vm.isQuickAIPresented)
        #expect(vm.input == "keep my draft")
        #expect(vm.attachmentTray.items.map(\.name) == ["ql-suspend-test.txt"])
    }

    @Test func submitWaitsForInFlightRetainedAttachmentResume() async {
        let service = MockQuickService()
        await service.setResponses([StreamDelta(text: "Loaded answer", finishReason: "stop")])
        let extractor = FakeAttachmentExtractor()
        let vm = makeViewModel(service: service, extractor: extractor)
        vm.openQuickAI()

        let ref = ChatAttachmentRef(
            kind: .text,
            name: "resumed.txt",
            characterCount: 22,
            contentHash: "hash-resumed"
        )
        let providerID = vm.activeProvider!.id
        vm.currentConversation = QuickConversation(
            providerID: providerID,
            model: "test-model",
            messages: [
                QuickMessage(role: .user, content: "first", attachments: [ref]),
                QuickMessage(role: .assistant, content: "first reply"),
            ]
        )
        // Simulate an in-flight resumeRetainedAttachments load that populates
        // attachmentStore shortly after loadConversation returns.
        vm.resumeAttachmentsTask = Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(30))
            vm.attachmentStore.storeText(
                AttachmentSessionStore.Text(text: "RESUMED_ARCHIVE_BODY", kindLabel: "Text file"),
                for: ref
            )
            vm.resumeAttachmentsTask = nil
        }

        vm.input = "Follow up right away"
        await vm.submit()

        let sent = await service.lastMessages.map(\.content).joined(separator: "\n")
        #expect(sent.contains("RESUMED_ARCHIVE_BODY"), "submit must wait for retained attachments to finish loading")
        #expect(!sent.contains("not loaded in this session"))
    }
}
