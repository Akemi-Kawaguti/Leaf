//
//  TextContentValidator.swift
//  Leaf
//

import Foundation

/// The limits that a free-text field accepts, such as a task title or a resident name.
///
/// Use the presets ``taskTitle`` and ``residentName``, or build your own:
///
/// ```swift
/// let rules = TextFieldRules(minLetters: 3, maxLength: 30, allowsDigits: true, maxEmojis: 2)
/// let issue = TextContentValidator.issue(in: "Lavar a louça 🍽️", rules: rules)
/// ```
nonisolated struct TextFieldRules: Equatable, Sendable {
    /// The minimum number of letters when the text has no emoji.
    var minLetters: Int
    /// The minimum number of letters when the text has at least one emoji.
    ///
    /// A text can't be made of emojis alone, so this value is never lower than ``minLetters``.
    var minLettersWithEmoji: Int
    /// The maximum number of characters, counting each emoji as one.
    var maxLength: Int
    /// Whether the digits `0` to `9` are accepted.
    var allowsDigits: Bool
    /// The maximum number of emojis.
    var maxEmojis: Int

    /// Creates the rules of a text field.
    ///
    /// - Parameters:
    ///   - minLetters: The minimum number of letters.
    ///   - minLettersWithEmoji: The minimum number of letters when the text has
    ///     an emoji. Defaults to `3`, raised to `minLetters` if that is higher.
    ///   - maxLength: The maximum number of characters.
    ///   - allowsDigits: Whether digits are accepted.
    ///   - maxEmojis: The maximum number of emojis.
    init(
        minLetters: Int,
        minLettersWithEmoji: Int = 3,
        maxLength: Int,
        allowsDigits: Bool,
        maxEmojis: Int = 2
    ) {
        self.minLetters = minLetters
        self.minLettersWithEmoji = max(minLetters, minLettersWithEmoji)
        self.maxLength = maxLength
        self.allowsDigits = allowsDigits
        self.maxEmojis = maxEmojis
    }

    /// The rules of a task title: 3 to 30 characters, digits allowed, at most 2 emojis.
    ///
    /// Thirty characters fit in two lines of the square task card.
    static let taskTitle = TextFieldRules(minLetters: 3, maxLength: 30, allowsDigits: true)

    /// The rules of a resident name: 2 to 20 characters, no digits, at most 2 emojis.
    ///
    /// Short names such as "Li" are accepted, but a name with an emoji needs at least 3 letters.
    static let residentName = TextFieldRules(minLetters: 2, maxLength: 20, allowsDigits: false)
}

/// A reason why a text can't be saved.
nonisolated enum TextValidationIssue: Equatable, Sendable {
    /// The text is empty or has only spaces.
    case empty
    /// The text has fewer letters than required.
    ///
    /// - Parameter minimum: The number of letters required.
    case tooFewLetters(minimum: Int)
    /// The text is longer than allowed.
    ///
    /// - Parameter maximum: The maximum number of characters.
    case tooLong(maximum: Int)
    /// The text has a character that isn't a letter, a Portuguese accent, a
    /// space, an allowed digit or an emoji.
    case invalidCharacters
    /// The text has more emojis than allowed.
    ///
    /// - Parameter maximum: The maximum number of emojis.
    case tooManyEmojis(maximum: Int)
    /// The text mentions drugs, crimes or weapons. See ``BlockedTermsFilter``.
    case blockedTerm

    /// A message in Portuguese that explains the issue to the user.
    var message: String {
        switch self {
        case .empty:
            return "Preencha este campo."
        case .tooFewLetters(let minimum):
            return "Use pelo menos \(minimum) letras."
        case .tooLong(let maximum):
            return "Use no máximo \(maximum) caracteres."
        case .invalidCharacters:
            return "Use apenas letras, acentos e espaços."
        case .tooManyEmojis(let maximum):
            return "Use no máximo \(maximum) emojis."
        case .blockedTerm:
            return "Esse texto tem palavras que não são permitidas no Leaf."
        }
    }
}

/// Cleans and validates the free text that users type in Leaf.
///
/// The validator accepts:
/// - Letters from `a` to `z`, in upper or lower case.
/// - The Portuguese letters `á à â ã é ê í ó ô õ ú ü ç`, in upper or lower case.
/// - Single spaces between words.
/// - Digits, when ``TextFieldRules/allowsDigits`` is `true`.
/// - Up to ``TextFieldRules/maxEmojis`` emojis, as long as the text also has enough letters.
///
/// Use ``sanitize(_:rules:)`` while the user types, ``issue(in:rules:)`` to
/// decide whether the text can be saved, and ``normalized(_:)`` to get the
/// value to save.
nonisolated enum TextContentValidator {
    /// The letters with Portuguese diacritics that are accepted.
    static let portugueseLetters: Set<Character> = [
        "á", "à", "â", "ã", "é", "ê", "í", "ó", "ô", "õ", "ú", "ü", "ç",
        "Á", "À", "Â", "Ã", "É", "Ê", "Í", "Ó", "Ô", "Õ", "Ú", "Ü", "Ç",
    ]

    // MARK: - Cleaning

    /// Cleans text while the user types.
    ///
    /// The method removes characters that aren't accepted, removes spaces at
    /// the start, replaces runs of spaces with a single space, drops emojis
    /// beyond the limit and cuts the text at ``TextFieldRules/maxLength``.
    /// A space at the end is kept, so the user can type the next word.
    ///
    /// Call it from `onChange(of:)` and assign the result only when it differs,
    /// to avoid an update loop:
    ///
    /// ```swift
    /// .onChange(of: title) { _, newValue in
    ///     let clean = TextContentValidator.sanitize(newValue, rules: .taskTitle)
    ///     if clean != newValue { title = clean }
    /// }
    /// ```
    ///
    /// - Parameters:
    ///   - text: The text typed by the user.
    ///   - rules: The rules of the field.
    /// - Returns: The cleaned text.
    static func sanitize(_ text: String, rules: TextFieldRules) -> String {
        var result = ""
        var emojiCount = 0
        var length = 0

        for character in text {
            guard length < rules.maxLength else { break }

            if character.isWhitespace {
                // No space at the start, and never two spaces in a row.
                guard let last = result.last, last != " " else { continue }
                result.append(" ")
                length += 1
                continue
            }

            if isEmoji(character) {
                guard emojiCount < rules.maxEmojis else { continue }
                emojiCount += 1
            } else if !isAllowedCharacter(character, rules: rules) {
                continue
            }

            result.append(character)
            length += 1
        }

        return result
    }

    /// Returns the text to save: trimmed, with single spaces between words.
    static func normalized(_ text: String) -> String {
        text.split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }

    // MARK: - Validation

    /// Returns the first reason why the text can't be saved, or `nil` if it is valid.
    ///
    /// The text is normalized with ``normalized(_:)`` before it's checked, so
    /// extra spaces don't make it invalid.
    ///
    /// - Parameters:
    ///   - text: The text to check.
    ///   - rules: The rules of the field.
    /// - Returns: The issue to show to the user, or `nil` when the text is valid.
    static func issue(in text: String, rules: TextFieldRules) -> TextValidationIssue? {
        let value = normalized(text)

        guard !value.isEmpty else { return .empty }

        if value.count > rules.maxLength {
            return .tooLong(maximum: rules.maxLength)
        }

        var letters = 0
        var emojis = 0

        for character in value {
            if character == " " { continue }

            if isEmoji(character) {
                emojis += 1
            } else if isLetter(character) {
                letters += 1
            } else if !isAllowedCharacter(character, rules: rules) {
                return .invalidCharacters
            }
        }

        if emojis > rules.maxEmojis {
            return .tooManyEmojis(maximum: rules.maxEmojis)
        }

        let minimumLetters = emojis > 0 ? rules.minLettersWithEmoji : rules.minLetters
        if letters < minimumLetters {
            return .tooFewLetters(minimum: minimumLetters)
        }

        if BlockedTermsFilter.containsBlockedTerm(value) {
            return .blockedTerm
        }

        return nil
    }

    /// Whether the text can be saved with the given rules.
    static func isValid(_ text: String, rules: TextFieldRules) -> Bool {
        issue(in: text, rules: rules) == nil
    }

    // MARK: - Characters

    /// Whether a character is an unaccented Latin letter or an accepted Portuguese letter.
    static func isLetter(_ character: Character) -> Bool {
        if portugueseLetters.contains(character) { return true }
        guard character.isASCII, let value = character.asciiValue else { return false }
        return (65...90).contains(value) || (97...122).contains(value)
    }

    /// Whether a character is shown as an emoji.
    ///
    /// Digits, `#` and `*` also have emoji forms in Unicode, but they only
    /// count as emojis when they are followed by an emoji selector, as in "1️⃣".
    static func isEmoji(_ character: Character) -> Bool {
        let scalars = character.unicodeScalars
        guard let first = scalars.first else { return false }

        if first.properties.isEmojiPresentation { return true }
        if scalars.count > 1 && scalars.contains(where: { $0.properties.isEmoji }) {
            return first.properties.isEmoji
        }
        return false
    }

    private static func isAllowedCharacter(_ character: Character, rules: TextFieldRules) -> Bool {
        if isLetter(character) { return true }
        if rules.allowsDigits, character.isASCII, character.isNumber { return true }
        return false
    }
}
