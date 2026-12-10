//
//  ResidentNameValidatorTests.swift
//  Leaf
//

import Testing
@testable import Leaf

@Suite("Resident name validation")
struct ResidentNameValidatorTests {

    @Test("Names with Portuguese letters are valid")
    func portugueseNamesAreValid() {
        #expect(ResidentNameValidator.isValid("João"))
        #expect(ResidentNameValidator.isValid("Conceição Araújo"))
    }

    @Test("Two-letter names are valid")
    func shortNamesAreValid() {
        #expect(ResidentNameValidator.isValid("Li"))
    }

    @Test("One-letter names are invalid")
    func oneLetterNameIsInvalid() {
        #expect(ResidentNameValidator.issue(in: "A") == .tooFewLetters(minimum: 2))
    }

    @Test("Digits are invalid in names")
    func digitsAreInvalid() {
        #expect(ResidentNameValidator.issue(in: "Ana 2") == .invalidCharacters)
    }

    @Test("Names above the maximum length are invalid")
    func longNameIsInvalid() {
        let name = String(repeating: "a", count: ResidentNameValidator.maxLength + 1)
        #expect(ResidentNameValidator.issue(in: name) == .tooLong(maximum: ResidentNameValidator.maxLength))
    }

    @Test("A name with an emoji needs at least 3 letters")
    func emojiNeedsThreeLetters() {
        #expect(ResidentNameValidator.issue(in: "Li 🌸") == .tooFewLetters(minimum: 3))
        #expect(ResidentNameValidator.isValid("Ana 🌸"))
    }

    @Test("Names with only emojis are invalid")
    func onlyEmojisAreInvalid() {
        #expect(ResidentNameValidator.isValid("🌸🌸") == false)
    }

    @Test("Names with blocked terms are invalid")
    func blockedTermsAreInvalid() {
        #expect(ResidentNameValidator.issue(in: "Traficante") == .blockedTerm)
    }
}
