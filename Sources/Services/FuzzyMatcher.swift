import Foundation

enum FuzzyMatcher {
    /// Case- and diacritic-insensitive form used for every comparison.
    static func fold(_ value: String) -> String {
        // ASCII has no diacritics. I is the exception to invariant ASCII
        // lowercase in locales such as Turkish, so leave it to Foundation.
        if value.utf8.allSatisfy({ $0 < 128 && $0 != 73 }) {
            return value.lowercased()
        }
        return value.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current)
    }

    static func score(query: String, candidate: String) -> Int? {
        score(foldedQuery: fold(query), foldedCandidate: fold(candidate))
    }

    /// Scores strings that were already passed through `fold`, so callers
    /// that compare one query against many candidates fold each side once.
    ///
    /// Both sides stream: no `Character` array is built for the needle or the
    /// candidate, and the scan returns at the character that completes the
    /// match instead of reading to the end of the candidate.
    static func score(foldedQuery: String, foldedCandidate: String) -> Int? {
        if foldedQuery.utf8.allSatisfy(isSingleByteCharacter),
           foldedCandidate.utf8.allSatisfy(isSingleByteCharacter) {
            return score(foldedQuery.utf8, foldedCandidate.utf8) { byte in
                (65...90).contains(byte) || (97...122).contains(byte)
            }
        }
        return score(foldedQuery, foldedCandidate, isLetter: \.isLetter)
    }

    // CR can combine with LF into one Character. All other ASCII bytes
    // are individual Characters when the entire string is ASCII.
    private static func isSingleByteCharacter(_ byte: UInt8) -> Bool {
        byte < 128 && byte != 13
    }

    private static func score<S: Sequence>(
        _ query: S, _ candidate: S, isLetter: (S.Element) -> Bool
    ) -> Int? where S.Element: Equatable {
        var needle = query.makeIterator()
        guard let first = needle.next() else { return 0 }
        var needleCharacter = first
        var score = 0
        // Character offset in the candidate, used for the position penalty
        // and for spotting a match that touches the previous one.
        var offset = 0
        var previousWasLetter = false
        var previousMatchOffset: Int?

        for character in candidate {
            if character == needleCharacter {
                score += 10
                // A word start (the first character, or after anything that
                // is not a letter) is worth more than a match inside a word.
                if !previousWasLetter { score += 8 }
                if let previousMatchOffset, offset == previousMatchOffset + 1 { score += 5 }
                score -= min(offset, 12)
                previousMatchOffset = offset
                if let next = needle.next() {
                    needleCharacter = next
                } else {
                    return score
                }
            }
            previousWasLetter = isLetter(character)
            offset += 1
        }
        return nil
    }
}
