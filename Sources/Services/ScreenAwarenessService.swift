import AppKit
import ApplicationServices
import Carbon
import Foundation

/// Everything Quick Launch can read about the window behind it, gathered
/// piece by piece so a capture still works when some pieces are missing.
struct CaptureContext: Equatable, Sendable {
    var appName: String
    var windowTitle: String?
    var selectedText: String?
    var focusedValue: String?
    var appText: String?
    var pageURL: String?
    /// Finder frontmost: paths highlighted in the front window, bounded to 20.
    var selectedFilePaths: [String] = []
    var hasScreenshot: Bool = false

    /// Human list for the attachment card: "Screenshot, App content, Selection".
    var includedSources: [String] {
        var list: [String] = []
        if hasScreenshot { list.append("Screenshot") }
        if pageURL != nil { list.append("Page") }
        if appText?.isEmpty == false { list.append("App content") }
        if focusedValue?.isEmpty == false { list.append("Focused field") }
        if selectedText?.isEmpty == false { list.append("Selection") }
        if !selectedFilePaths.isEmpty { list.append("Files") }
        return list
    }

    var captureTypeTitle: String {
        let hasText = (appText?.isEmpty == false) || (selectedText?.isEmpty == false) || (focusedValue?.isEmpty == false)
            || !selectedFilePaths.isEmpty
        switch (hasScreenshot, hasText) {
        case (true, true): return "Screenshot + App Content"
        case (true, false): return "Screenshot"
        case (false, true): return "App Content"
        case (false, false): return "Window Metadata"
        }
    }

    /// Text block placed before the question so a text-only model still
    /// knows what the user is looking at. Bounded so it never swamps the prompt.
    /// Pass `includeSelectedText: false` when the selection already travels as
    /// a `{selection}` source, so it is not sent twice.
    func promptPreamble(limit: Int = 6_000, includeSelectedText: Bool = true) -> String {
        var lines: [String] = []
        var header = "Context from \(appName)"
        if let windowTitle, !windowTitle.isEmpty { header += " (window: \(windowTitle))" }
        if let pageURL, !pageURL.isEmpty { header += ", page: \(pageURL)" }
        lines.append(header + ".")
        if let focusedValue, !focusedValue.isEmpty, focusedValue != selectedText {
            lines.append("Focused field:\n\(focusedValue)")
        }
        if !selectedFilePaths.isEmpty {
            lines.append("Selected files:\n" + selectedFilePaths.joined(separator: "\n"))
        }
        if let appText, !appText.isEmpty {
            lines.append("Readable text in the window:\n\(appText)")
        }
        var joined = lines.joined(separator: "\n\n")
        if joined.count > limit {
            joined = String(joined.prefix(limit)) + "…"
        }
        // Explicitly chosen text is kept whole. The ambient window dump
        // remains bounded; the model's ContextBudget handles total size and
        // reports any request-level trimming.
        if includeSelectedText, let selectedText, !selectedText.isEmpty {
            joined += "\n\nSelected text:\n\(selectedText)"
        }
        return joined
    }
}

/// Accessibility walk of the focused window: title, selection, focused
/// field, readable static text, and the page URL when a web area is present.
@MainActor
final class ScreenAwarenessService: ScreenAwarenessReading {
    static let maximumAppText = 4_000
    static let maximumElements = 400
    static let maximumDepth = 8
    /// Per-call AX IPC timeout so a sluggish Electron/browser/Finder window
    /// cannot stall the main thread for macOS's 6-second default.
    nonisolated static let axMessagingTimeout: Float = 0.15
    /// Whole-walk wall-clock ceiling for `readContext(for:)`.
    nonisolated static let maximumWalkDuration: Duration = .milliseconds(400)

    func readContext(for target: SelectionTarget) -> CaptureContext {
        var context = CaptureContext(appName: target.applicationName)
        guard AXIsProcessTrusted() else { return context }
        let clock = ContinuousClock()
        let deadline = clock.now.advanced(by: Self.maximumWalkDuration)
        let application = AXUIElementCreateApplication(target.processIdentifier)
        AXUIElementSetMessagingTimeout(application, Self.axMessagingTimeout)
        guard let window = element(application, kAXFocusedWindowAttribute) else { return context }
        AXUIElementSetMessagingTimeout(window, Self.axMessagingTimeout)
        context.windowTitle = string(window, kAXTitleAttribute)

        if let focused = element(application, kAXFocusedUIElementAttribute) {
            AXUIElementSetMessagingTimeout(focused, Self.axMessagingTimeout)
            context.selectedText = string(focused, kAXSelectedTextAttribute)?.nilIfBlank
            if let value = string(focused, kAXValueAttribute)?.nilIfBlank, value.count <= 2_000 {
                context.focusedValue = value
            }
        }

        var collected: [String] = []
        var total = 0
        var visited = 0
        var url: String?
        walk(window, depth: 0, visited: &visited, deadline: deadline, clock: clock) { node, role in
            if url == nil, role == "AXWebArea" {
                url = string(node, "AXURL") ?? (attribute(node, "AXURL") as? URL)?.absoluteString
            }
            guard total < Self.maximumAppText else { return }
            guard ["AXStaticText", "AXTextArea", "AXTextField", "AXHeading", "AXLink", "AXButton"].contains(role) else { return }
            let text = (string(node, kAXValueAttribute) ?? string(node, kAXTitleAttribute) ?? string(node, kAXDescriptionAttribute))?
                .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            guard text.count > 1, !collected.contains(text) else { return }
            collected.append(text)
            total += text.count + 1
        }
        context.pageURL = url
        if !collected.isEmpty {
            context.appText = String(collected.joined(separator: "\n").prefix(Self.maximumAppText))
        }
        if target.applicationName == "Finder" {
            context.selectedFilePaths = Self.finderSelectedFilePaths(window: window, deadline: deadline, clock: clock)
        }
        return context
    }

    /// The rows highlighted in a Finder list, gallery, or icon view, as file
    /// paths. Bounded to 20 so a Select All cannot flood the prompt.
    static func finderSelectedFilePaths(
        window: AXUIElement,
        deadline: ContinuousClock.Instant = ContinuousClock().now.advanced(by: maximumWalkDuration),
        clock: ContinuousClock = ContinuousClock()
    ) -> [String] {
        AXUIElementSetMessagingTimeout(window, axMessagingTimeout)
        let direct = selectedURLPaths(in: window, attribute: kAXSelectedRowsAttribute)
        if !direct.isEmpty { return direct }

        // In Finder, selection usually lives on an inner AXOutline, AXBrowser,
        // AXList, or AXGroup (icon/gallery view) rather than the window itself.
        var queue: [(AXUIElement, Int)] = [(window, 0)]
        var visited = 0
        let containerRoles: Set<String> = ["AXOutline", "AXBrowser", "AXList", "AXTable", "AXGroup"]
        while !queue.isEmpty, visited < maximumElements, clock.now < deadline {
            let (node, depth) = queue.removeFirst()
            visited += 1
            AXUIElementSetMessagingTimeout(node, axMessagingTimeout)
            var roleRef: CFTypeRef?
            let role = (AXUIElementCopyAttributeValue(node, kAXRoleAttribute as CFString, &roleRef) == .success)
                ? (roleRef as? String ?? "") : ""
            if depth > 0, containerRoles.contains(role) {
                let fromRows = selectedURLPaths(in: node, attribute: kAXSelectedRowsAttribute)
                if !fromRows.isEmpty { return fromRows }
                let fromChildren = selectedURLPaths(in: node, attribute: kAXSelectedChildrenAttribute)
                if !fromChildren.isEmpty { return fromChildren }
            }
            guard depth < maximumDepth else { continue }
            var childrenRef: CFTypeRef?
            if AXUIElementCopyAttributeValue(node, kAXChildrenAttribute as CFString, &childrenRef) == .success,
               let children = childrenRef as? [AXUIElement] {
                for child in children.prefix(40) {
                    queue.append((child, depth + 1))
                }
            }
        }
        return []
    }

    private static func selectedURLPaths(in element: AXUIElement, attribute: String) -> [String] {
        var raw: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, attribute as CFString, &raw) == .success,
              let items = raw as? [AXUIElement]
        else { return [] }
        var paths: [String] = []
        for item in items.prefix(20) {
            AXUIElementSetMessagingTimeout(item, axMessagingTimeout)
            var value: CFTypeRef?
            guard AXUIElementCopyAttributeValue(item, "AXURL" as CFString, &value) == .success,
                  let url = value as? URL ?? (value as? NSURL)?.absoluteURL
            else { continue }
            paths.append(url.path)
        }
        return paths
    }

    /// The system tool draws the selection rectangle; the file is read and
    /// deleted right away so nothing lingers on disk.
    ///
    /// A hotkey fires on key-down, so its modifiers are still held when the
    /// selector opens. In `screencapture -i` a held Control sends the capture
    /// to the clipboard instead of the file, and Shift or Option change the
    /// drag, so the selector waits until they are released. If a capture
    /// still lands on the clipboard, it is read from there.
    func captureArea() async -> QuickImageAttachment? {
        await Self.waitForCaptureModifiersRelease()
        let pasteboard = NSPasteboard.general
        let changeCount = pasteboard.changeCount
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("quick-launch-area-\(UUID().uuidString).png")
        guard let result = await AppLog.attemptAsync("Run screencapture", logger: AppLog.process, {
            try await ProcessRunner.run(
                executable: URL(fileURLWithPath: "/usr/sbin/screencapture"),
                arguments: ["-i", "-x", "-t", "png", url.path]
            )
        }) else { return nil }
        defer { try? FileManager.default.removeItem(at: url) }
        if let data = try? Data(contentsOf: url), !data.isEmpty {
            return ClipboardImageReader.attachment(data: data, mimeType: "image/png")
        }
        if pasteboard.changeCount != changeCount,
           let attachment = ClipboardImageReader.attachment(from: pasteboard) {
            return attachment
        }
        // A cancelled capture (Escape) leaves no file; that is not an error.
        if result.status != 0 || !result.stderr.isEmpty {
            AppLog.process.error(
                "screencapture exited \(result.status, privacy: .public): \(result.stderrText, privacy: .public)"
            )
        }
        return nil
    }

    /// True while a key that changes what `screencapture -i` does is held.
    nonisolated static func holdsCaptureModifiers(_ flags: NSEvent.ModifierFlags) -> Bool {
        !flags.intersection([.control, .option, .shift, .command]).isEmpty
    }

    /// Waits, at most `limit`, for the hotkey's modifiers to come up.
    static func waitForCaptureModifiersRelease(limit: Duration = .seconds(2)) async {
        let clock = ContinuousClock()
        let deadline = clock.now + limit
        while holdsCaptureModifiers(NSEvent.modifierFlags), clock.now < deadline {
            try? await Task.sleep(for: .milliseconds(15))
        }
    }

    // MARK: Accessibility helpers

    private func walk(
        _ node: AXUIElement,
        depth: Int,
        visited: inout Int,
        deadline: ContinuousClock.Instant,
        clock: ContinuousClock,
        visit: (AXUIElement, String) -> Void
    ) {
        guard depth <= Self.maximumDepth, visited < Self.maximumElements, clock.now < deadline else { return }
        visited += 1
        AXUIElementSetMessagingTimeout(node, Self.axMessagingTimeout)
        let role = string(node, kAXRoleAttribute) ?? ""
        visit(node, role)
        guard clock.now < deadline,
              let children = attribute(node, kAXChildrenAttribute) as? [AXUIElement]
        else { return }
        for child in children.prefix(80) {
            if clock.now >= deadline { break }
            walk(child, depth: depth + 1, visited: &visited, deadline: deadline, clock: clock, visit: visit)
        }
    }

    private func attribute(_ node: AXUIElement, _ name: String) -> AnyObject? {
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(node, name as CFString, &value) == .success else { return nil }
        return value
    }

    private func element(_ node: AXUIElement, _ name: String) -> AXUIElement? {
        guard let value = attribute(node, name), CFGetTypeID(value) == AXUIElementGetTypeID() else { return nil }
        return unsafeDowncast(value, to: AXUIElement.self)
    }

    private func string(_ node: AXUIElement, _ name: String) -> String? {
        attribute(node, name) as? String
    }
}

private extension String {
    var nilIfBlank: String? {
        trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : self
    }
}

/// Recognises a double tap of one modifier key (right ⌘ by default) from
/// `flagsChanged` events. Pure state machine; the monitor feeds it.
struct ModifierDoubleTapDetector {
    let keyCode: UInt16
    let window: TimeInterval
    private var lastRelease: TimeInterval?
    private var pressedAt: TimeInterval?
    private var otherKeyDuringPress = false

    init(keyCode: UInt16 = 54, window: TimeInterval = 0.35) {
        self.keyCode = keyCode
        self.window = window
    }

    /// Returns true when this event completes a double tap.
    mutating func handleFlagsChanged(keyCode: UInt16, isDown: Bool, at time: TimeInterval) -> Bool {
        guard keyCode == self.keyCode else {
            otherKeyDuringPress = true
            lastRelease = nil
            return false
        }
        if isDown {
            pressedAt = time
            otherKeyDuringPress = false
            return false
        }
        defer { pressedAt = nil }
        guard !otherKeyDuringPress, let pressedAt, time - pressedAt < window else {
            lastRelease = nil
            return false
        }
        if let lastRelease, time - lastRelease < window {
            self.lastRelease = nil
            return true
        }
        lastRelease = time
        return false
    }

    /// Anything that shows ⌘ was part of a shortcut cancels a pending tap:
    /// an ordinary key press, a click, or another app coming forward (⌘Tab,
    /// whose Tab never reaches a global key monitor).
    mutating func handleInterruption() {
        otherKeyDuringPress = true
        lastRelease = nil
    }
}

/// Watches modifier keys system-wide for the double tap. Needs Accessibility,
/// which Quick Launch already asks for.
///
/// A global monitor misses keys a hotkey consumed and every key under Secure
/// Keyboard Entry, so two quick right-⌘ shortcuts there looked like a double
/// tap and attached a screenshot uninvited. Clicks and app switches cancel
/// a tap too, and nothing fires while secure input is on.
@MainActor
final class ModifierDoubleTapMonitor {
    private var detector = ModifierDoubleTapDetector()
    private var monitors: [Any] = []
    private var activationObserver: (any NSObjectProtocol)?
    var onDoubleTap: (() -> Void)?

    /// `NX_DEVICERCMDKEYMASK`: the right ⌘ key itself, not either ⌘.
    static let rightCommandDeviceMask: UInt = 0x10

    func start() {
        stop()
        let flags: (NSEvent) -> Void = { [weak self] event in
            guard let self else { return }
            let isDown = event.modifierFlags.rawValue & Self.rightCommandDeviceMask != 0
            if self.detector.handleFlagsChanged(keyCode: event.keyCode, isDown: isDown, at: event.timestamp),
               !IsSecureEventInputEnabled() {
                self.onDoubleTap?()
            }
        }
        let interrupt: (NSEvent) -> Void = { [weak self] _ in self?.detector.handleInterruption() }
        let interruptions: NSEvent.EventTypeMask = [.keyDown, .leftMouseDown, .rightMouseDown, .otherMouseDown]
        if let global = NSEvent.addGlobalMonitorForEvents(matching: .flagsChanged, handler: flags) { monitors.append(global) }
        if let globalKeys = NSEvent.addGlobalMonitorForEvents(matching: interruptions, handler: interrupt) {
            monitors.append(globalKeys)
        }
        monitors.append(NSEvent.addLocalMonitorForEvents(matching: .flagsChanged) { event in flags(event); return event } as Any)
        monitors.append(NSEvent.addLocalMonitorForEvents(matching: interruptions) { event in interrupt(event); return event } as Any)
        activationObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didActivateApplicationNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.detector.handleInterruption() }
        }
    }

    func stop() {
        for monitor in monitors { NSEvent.removeMonitor(monitor) }
        monitors.removeAll()
        if let activationObserver {
            NSWorkspace.shared.notificationCenter.removeObserver(activationObserver)
        }
        activationObserver = nil
    }
}
