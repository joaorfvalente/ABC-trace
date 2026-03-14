import Foundation

// MARK: - CharacterCategory

enum CharacterCategory: String, CaseIterable, Identifiable {
    case uppercaseLetters = "uppercase"
    case lowercaseLetters = "lowercase"
    case numbers          = "numbers"
    case words            = "words"

    var id: String { rawValue }

    var localisationKey: String {
        switch self {
        case .uppercaseLetters: return "category_uppercase"
        case .lowercaseLetters: return "category_lowercase"
        case .numbers:          return "category_numbers"
        case .words:            return "category_words"
        }
    }

    var emoji: String {
        switch self {
        case .uppercaseLetters: return "🔤"
        case .lowercaseLetters: return "🔡"
        case .numbers:          return "🔢"
        case .words:            return "📝"
        }
    }

    /// All tracing characters that belong to this category.
    var characters: [TracingCharacter] {
        switch self {
        case .uppercaseLetters:
            return (65...90).map { TracingCharacter(display: String(UnicodeScalar($0)!), category: self) }
        case .lowercaseLetters:
            return (97...122).map { TracingCharacter(display: String(UnicodeScalar($0)!), category: self) }
        case .numbers:
            return (0...9).map { TracingCharacter(display: "\($0)", category: self) }
        case .words:
            // Short (3–4 letter) bilingual words suitable for 3–5 year-olds.
            return [
                "cat", "dog", "sun", "hat", "cup",
                "sol", "lua", "mar", "rio", "céu",
                "pão", "mel", "ovo", "asa", "bola"
            ].map { TracingCharacter(display: $0, category: self) }
        }
    }
}

// MARK: - TracingCharacter

/// A single character (letter, digit, or word) that can be traced.
struct TracingCharacter: Identifiable, Hashable {
    let id: String
    let display: String
    let category: CharacterCategory

    init(display: String, category: CharacterCategory) {
        self.display   = display
        self.category  = category
        self.id        = "\(category.rawValue)_\(display)"
    }

    func hash(into hasher: inout Hasher) { hasher.combine(id) }
    static func == (lhs: TracingCharacter, rhs: TracingCharacter) -> Bool { lhs.id == rhs.id }
}
