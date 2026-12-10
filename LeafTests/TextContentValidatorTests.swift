//
//  TextContentValidatorTests.swift
//  Leaf
//

import Testing
@testable import Leaf

@Suite("Text content validation")
struct TextContentValidatorTests {

    // MARK: - sanitize

    @Test("Sanitize removes special characters and keeps Portuguese letters")
    func sanitizeRemovesSpecialCharacters() {
        let clean = TextContentValidator.sanitize("Lavar #a $louça!", rules: .taskTitle)
        #expect(clean == "Lavar a louça")
    }

    @Test("Sanitize removes leading spaces and collapses repeated spaces")
    func sanitizeCollapsesSpaces() {
        let clean = TextContentValidator.sanitize("   Lavar     a  louça", rules: .taskTitle)
        #expect(clean == "Lavar a louça")
    }

    @Test("Sanitize keeps one trailing space so the next word can be typed")
    func sanitizeKeepsTrailingSpace() {
        #expect(TextContentValidator.sanitize("Lavar  ", rules: .taskTitle) == "Lavar ")
    }

    @Test("Sanitize cuts the text at the maximum length")
    func sanitizeCutsAtMaximum() {
        let long = String(repeating: "a", count: 50)
        #expect(TextContentValidator.sanitize(long, rules: .taskTitle).count == TextFieldRules.taskTitle.maxLength)
    }

    @Test("Sanitize drops emojis beyond the limit")
    func sanitizeDropsExtraEmojis() {
        #expect(TextContentValidator.sanitize("Regar 🌱💧🌻", rules: .taskTitle) == "Regar 🌱💧")
    }

    @Test("Sanitize removes digits from names")
    func sanitizeRemovesDigitsFromNames() {
        #expect(TextContentValidator.sanitize("Ana2", rules: .residentName) == "Ana")
    }

    @Test("Sanitize turns line breaks into a single space")
    func sanitizeReplacesLineBreaks() {
        #expect(TextContentValidator.sanitize("Lavar\n\nlouça", rules: .taskTitle) == "Lavar louça")
    }

    // MARK: - emoji detection

    @Test("Emoji detection recognizes emojis and ignores plain characters")
    func emojiDetection() {
        #expect(TextContentValidator.isEmoji("😀"))
        #expect(TextContentValidator.isEmoji("❤️"))
        #expect(TextContentValidator.isEmoji("👍🏽"))
        #expect(TextContentValidator.isEmoji("🇧🇷"))
        #expect(TextContentValidator.isEmoji("1") == false)
        #expect(TextContentValidator.isEmoji("a") == false)
        #expect(TextContentValidator.isEmoji("ç") == false)
    }
}
