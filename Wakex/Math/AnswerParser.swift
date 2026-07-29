import Foundation

enum AnswerParser {
    static func parse(_ input: String) -> Int? {
        let trimmed = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            return nil
        }

        let normalized = trimmed.hasPrefix("+")
            ? String(trimmed.dropFirst())
            : trimmed

        guard normalized != "-" else {
            return nil
        }

        let characters = Array(normalized)
        guard characters.enumerated().allSatisfy({ index, character in
            character.isNumber || (index == 0 && character == "-")
        }) else {
            return nil
        }

        return Int(normalized)
    }
}
