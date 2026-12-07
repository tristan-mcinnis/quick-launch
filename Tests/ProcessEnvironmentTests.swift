import Foundation
import Testing
@testable import QuickLaunch

/// The live child process environment: scripts the user's own skills run
/// must find CLIs like `op` (1Password), which an app started from the Dock
/// cannot, because launchd's PATH has none of the CLI directories.
@Suite("Child process environment")
struct ProcessEnvironmentTests {
    @Test func theChildsPATHFindsHomebrewAndTheCLIDirectories() {
        let merged = ProcessRunner.mergedEnvironment(["PATH": "/usr/bin:/bin", "HOME": "/Users/t"])
        let path = try! #require(merged["PATH"])
        let prefix = ExecutableResolver.searchDirectories().map(\.path).joined(separator: ":")
        #expect(path.hasPrefix(prefix + ":"), "CLI directories come first: \(path)")
        #expect(path.hasSuffix(":/usr/bin:/bin"), "the inherited PATH survives: \(path)")
        #expect(merged["HOME"] == "/Users/t", "other variables pass through")
        // The 1Password CLI resolves on the merged PATH exactly as a login
        // shell would find it.
        let op = ExecutableResolver.resolve("op")
        #expect(op != nil, "op is on this Mac")
        #expect(path.split(separator: ":").contains(Substring(op?.deletingLastPathComponent().path ?? "/none")))
    }

    @Test func aMissingPATHStillGetsTheCLIDirectories() {
        let merged = ProcessRunner.mergedEnvironment([:])
        let path = try! #require(merged["PATH"])
        #expect(path.contains("/opt/homebrew/bin"))
        #expect(path.contains("/usr/local/bin"))
        #expect(path.contains("/usr/bin"))
    }
}
