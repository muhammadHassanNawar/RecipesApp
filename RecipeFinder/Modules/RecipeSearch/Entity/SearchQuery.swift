import Foundation

/// Search text that is ready to send: not empty, English letters and spaces only, single spaces.
struct SearchQuery: Equatable {
    enum ValidationError: Error {
        case empty
        case unsupportedCharacters
    }

    let text: String

    init(_ input: String) throws {
        let words = input.components(separatedBy: .whitespacesAndNewlines).filter { !$0.isEmpty }
        guard !words.isEmpty else { throw ValidationError.empty }
        let isEnglish = words.joined().unicodeScalars.allSatisfy {
            ("a"..."z").contains($0) || ("A"..."Z").contains($0)
        }
        guard isEnglish else { throw ValidationError.unsupportedCharacters }
        text = words.joined(separator: " ")
    }
}
