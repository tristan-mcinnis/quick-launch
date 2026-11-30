import Foundation
import Testing
@testable import QuickLaunch

/// Measures the synchronous root search work, without AppKit drawing or a
/// provider. Each sample changes the query and reads the ranked rows.
/// QUICK_LAUNCH_PERF=1 swift test -c release --filter RootLauncherSearchPerformanceTests
@Suite("Root launcher search performance",
    .enabled(if: ProcessInfo.processInfo.environment["QUICK_LAUNCH_PERF"] == "1")
)
@MainActor
struct RootLauncherSearchPerformanceTests {
    @Test func changingQueries() {
        let apps = [
            "Finder", "Safari", "Spotify", "Slack", "Messages", "Mail", "Calendar", "Notes",
            "Microsoft Word", "Microsoft Excel", "Microsoft PowerPoint", "System Settings",
            "Visual Studio Code", "Terminal", "Activity Monitor", "App Store", "Preview",
            "Photos", "QuickTime Player", "Dictionary", "Voice Memos", "Time Machine",
            "Disk Utility", "Font Book", "Image Capture", "TextEdit", "Music", "Maps",
            "Keynote", "Numbers", "Pages", "Contacts", "Reminders", "Books", "Chess",
            "Passwords", "Shortcuts", "Calculator", "Freeform", "Photo Booth", "FaceTime",
            "Screenshot", "Console", "Migration Assistant", "Script Editor", "Automator",
            "Google Chrome", "Firefox", "Obsidian", "Zoom", "VLC", "Docker Desktop",
            "Android Studio", "Xcode", "Color Picker", "Archive Utility", "Café Studio",
        ].enumerated().map { index, name in
            LaunchableApplication(
                name: name,
                bundleIdentifier: "fixture.app.\(index)",
                url: URL(fileURLWithPath: "/Fixture/\(name).app"),
                alternateNames: name == "Visual Studio Code" ? ["Code", "VS Code"] : []
            )
        }
        var settings = QuickSettings()
        settings.historyEnabled = false
        settings.launcherItemConfigurations = [
            LauncherItemConfiguration(kind: .application, itemID: apps[3].id, alias: "work chat"),
            LauncherItemConfiguration(kind: .application, itemID: apps[1].id, isHidden: true),
        ]
        let model = QuickViewModel(settings: settings, applicationCatalog: BenchmarkApplicationCatalog(applications: apps))
        let queries = [
            "s", "sp", "spot", "spotfy", "f", "fi", "finder", "cl", "clip", "clipboard",
            "w", "work", "work chat", "v", "vs", "vs code", "sy", "system sett", "dark mode",
            "caf", "café", "em", "emoji", "scre", "screenshots", "double qqq", "zzzzzzz", "5+7",
        ]
        // Default actions receive fresh UUIDs in each process. Their fixture
        // positions give those same rows stable identities for comparison.
        let stableActionIDs = Dictionary(uniqueKeysWithValues: model.savedActionItems.enumerated().map {
            ($0.element.id, "fixture-action:\($0.offset)")
        })
        let clock = ContinuousClock()
        var elapsed: [Duration] = []
        var firstPass: [String] = []
        for round in 0..<32 {
            for query in queries {
                let start = clock.now
                model.input = query
                let results = model.launcherMatches
                let duration = start.duration(to: clock.now)
                if round >= 2 { elapsed.append(duration) }
                if round == 0 {
                    firstPass.append(results.map { row in
                        let id = stableActionIDs[row.id] ?? row.id
                        return "\(id):\(QuickViewModel.displayTitle(row)):\(QuickViewModel.displayDetail(row))"
                    }.joined(separator: "|"))
                }
            }
        }
        elapsed.sort()
        let fingerprint = StableIdentifier.make(firstPass.joined(separator: "\n"))
        print("PERF root-search median=\(elapsed[elapsed.count / 2]) p95=\(elapsed[(elapsed.count * 95 + 99) / 100 - 1]) n=\(elapsed.count) fingerprint=\(fingerprint)")
        #expect(firstPass.count == queries.count)
        #expect(firstPass.allSatisfy { !$0.isEmpty })
    }
}

@MainActor
private final class BenchmarkApplicationCatalog: ApplicationCatalogServicing {
    let applications: [LaunchableApplication]

    init(applications: [LaunchableApplication]) { self.applications = applications }

    func launch(_ application: LaunchableApplication) -> Bool { false }
}
