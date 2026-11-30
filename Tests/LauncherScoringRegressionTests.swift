import Foundation
import Testing
@testable import QuickLaunch

/// Pins launcher ranking against the rule it is written to.
///
/// `FuzzyMatcher.score` now streams both strings instead of building
/// `Character` arrays. The array version is kept here, verbatim, as the
/// reference: every query and candidate pair must score the same, and the
/// exact numbers are pinned so a later refactor cannot quietly re-rank the
/// list.
@Suite("Launcher scoring regression")
struct LauncherScoringRegressionTests {

    /// FuzzyMatcher.score as it stood before the streaming rewrite.
    private func referenceScore(foldedQuery: String, foldedCandidate: String) -> Int? {
        let needle = Array(foldedQuery)
        guard !needle.isEmpty else { return 0 }
        let haystack = Array(foldedCandidate)
        var needleIndex = 0
        var score = 0
        var previousMatch: Int?

        for index in haystack.indices where needleIndex < needle.count {
            guard haystack[index] == needle[needleIndex] else { continue }
            score += 10
            if index == haystack.startIndex || !haystack[haystack.index(before: index)].isLetter {
                score += 8
            }
            if let previousMatch, index == previousMatch + 1 { score += 5 }
            score -= min(index, 12)
            previousMatch = index
            needleIndex += 1
        }
        return needleIndex == needle.count ? score : nil
    }

    /// Queries and candidates the matcher has to get right: word starts,
    /// punctuation, runs of letters, accents, combining marks, CJK, emoji,
    /// and the empty string.
    private static let corpus: [String] = [
        "",
        "a", "ab", "abc", "s", "st", "smrz", "drk", "dark mode", "toggle dark mode",
        "summarize", "rewrite as email", "spotify", "github desktop", "git", "hub",
        "a-b", "a_b", "a.b", "-ab", "ab-", "a b", "  ab  ", "a1", "12ab",
        "cafe", "café", "cafe\u{301}", "naïve", "tōkyō", "İstanbul", "i\u{307}",
        "東京", "中文", "日本 東京", "🚀", "🚀ab", "a🚀b",
        "A\tB", "a\rb", "a\nb", "a\r\nb", "a\u{0}b", "K", "K",
        "supercalifragilisticexpialidocious",
    ]

    @Test func streamingScoreMatchesTheArrayRuleOnEveryPair() {
        for query in Self.corpus {
            for candidate in Self.corpus {
                #expect(
                    FuzzyMatcher.score(foldedQuery: query, foldedCandidate: candidate)
                        == referenceScore(foldedQuery: query, foldedCandidate: candidate),
                    "query \(query.debugDescription) against candidate \(candidate.debugDescription)"
                )
            }
        }
    }

    @Test func scoresTheDocumentedNumbers() {
        // Two adjacent word-start letters: 10 + 8, then 10 + 5 - 1.
        #expect(FuzzyMatcher.score(foldedQuery: "ab", foldedCandidate: "ab") == 32)
        // A single leading match: 10 for the letter, 8 for the word start.
        #expect(FuzzyMatcher.score(foldedQuery: "a", foldedCandidate: "a") == 18)
        // A gap costs the ground it covers: s at 0, then t at 3.
        #expect(FuzzyMatcher.score(foldedQuery: "st", foldedCandidate: "spotify") == 25)
        #expect(FuzzyMatcher.score(foldedQuery: "smrz", foldedCandidate: "summarize") == 34)
        #expect(FuzzyMatcher.score(foldedQuery: "eml", foldedCandidate: "rewrite as email") == 5)
        // The position penalty stops growing after twelve characters, so a
        // lone letter that far in still scores -2, not -4.
        #expect(FuzzyMatcher.score(foldedQuery: "b", foldedCandidate: "aaaaaaaaaaaaaab") == -2)
        // A match after punctuation takes the word-start bonus again.
        #expect(FuzzyMatcher.score(foldedQuery: "ab", foldedCandidate: "a-b") == 34)
        #expect(
            FuzzyMatcher.score(foldedQuery: "ab", foldedCandidate: "a-b")
                == FuzzyMatcher.score(foldedQuery: "ab", foldedCandidate: "a b")
        )
    }

    @Test func rejectsAMissingLetterAndScoresAnEmptyQueryZero() {
        #expect(FuzzyMatcher.score(foldedQuery: "xyz", foldedCandidate: "summarize") == nil)
        #expect(FuzzyMatcher.score(foldedQuery: "", foldedCandidate: "summarize") == 0)
        #expect(FuzzyMatcher.score(foldedQuery: "ab", foldedCandidate: "") == nil)
    }

    @Test func foldingMatchesFoundation() {
        let ascii = (0..<128).compactMap(UnicodeScalar.init).map(String.init)
        for value in ascii + Self.corpus + [ascii.joined(), "HELLO WORLD", "Istanbul"] {
            #expect(FuzzyMatcher.fold(value) == value.folding(
                options: [.caseInsensitive, .diacriticInsensitive], locale: .current
            ))
        }
    }

    @Test func foldsBothSidesThroughThePublicScore() {
        #expect(
            FuzzyMatcher.score(query: "SM", candidate: "Summarize")
                == FuzzyMatcher.score(foldedQuery: "sm", foldedCandidate: "summarize")
        )
        #expect(FuzzyMatcher.score(query: "cafe", candidate: "Café") != nil)
        #expect(FuzzyMatcher.score(query: "東京", candidate: "東京駅") != nil)
    }
}

/// Pins the bonuses `matchScore` layers over the fuzzy score, which the
/// launcher's ordering depends on.
@Suite("Launcher match score")
@MainActor
struct LauncherMatchScoreTests {

    @Test func exactTitleBeatsPrefixBeatsPhraseBeatsFuzzy() {
        let vm = QuickViewModel()
        let query = FuzzyMatcher.fold("dark mode")
        let exact = vm.matchScore(foldedQuery: query, title: "Dark Mode", alias: "")
        let prefix = vm.matchScore(foldedQuery: query, title: "Dark Mode Toggle", alias: "")
        let phrase = vm.matchScore(foldedQuery: query, title: "Toggle Dark Mode", alias: "")
        let fuzzy = vm.matchScore(foldedQuery: FuzzyMatcher.fold("drk"), title: "Dark Mode", alias: "")

        #expect(exact != nil)
        #expect(prefix != nil)
        #expect(phrase != nil)
        #expect(fuzzy != nil)
        if let exact, let prefix, let phrase, let fuzzy {
            #expect(exact > prefix)
            #expect(prefix > phrase)
            #expect(phrase > fuzzy)
        }
    }

    @Test func anExactAliasOutranksTheSameTitleMatch() {
        let vm = QuickViewModel()
        let query = FuzzyMatcher.fold("tr")
        let withAlias = vm.matchScore(foldedQuery: query, title: "Translate", alias: "tr")
        let titleOnly = vm.matchScore(foldedQuery: query, title: "Translate", alias: "")

        #expect(withAlias != nil)
        #expect(titleOnly != nil)
        if let withAlias, let titleOnly {
            #expect(withAlias > titleOnly)
        }
    }

    @Test func aWholeKeywordWordOutranksAKeywordPrefix() {
        let vm = QuickViewModel()
        let query = FuzzyMatcher.fold("meet")
        let exactWord = vm.matchScore(foldedQuery: query, title: "Zoom", alias: "", keywords: "notes meet")
        let prefixWord = vm.matchScore(foldedQuery: query, title: "Zoom", alias: "", keywords: "meeting notes")

        #expect(exactWord != nil)
        #expect(prefixWord != nil)
        if let exactWord, let prefixWord {
            #expect(exactWord > prefixWord)
        }
        // A keyword hit alone still finds the row when the title misses.
        #expect(vm.matchScore(foldedQuery: query, title: "Zoom", alias: "", keywords: "") == nil)
    }
}
