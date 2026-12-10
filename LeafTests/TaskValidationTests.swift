//
//  TaskValidationTests.swift
//  Leaf
//
//  Created by Mirella Bransford Lourenço on 08/12/26.
//

import Testing
@testable import Leaf

@Suite("Task title validation")
struct TaskValidationTests {

    @Test("Empty title is invalid")
    func emptyTitleIsInvalid() {
        #expect(TaskTitleValidator.isValid("") == false)
        #expect(TaskTitleValidator.issue(in: "") == .empty)
    }

    @Test("Title with only spaces is invalid")
    func titleWithOnlySpacesIsInvalid() {
        #expect(TaskTitleValidator.isValid("   ") == false)
    }

    @Test("Title with less than 3 letters is invalid")
    func titleBelowMinimumIsInvalid() {
        #expect(TaskTitleValidator.isValid("AB") == false)
        #expect(TaskTitleValidator.issue(in: "AB") == .tooFewLetters(minimum: 3))
    }

    @Test("Title with exactly 3 letters is valid")
    func titleAtMinimumIsValid() {
        #expect(TaskTitleValidator.isValid("ABC") == true)
    }

    @Test("Title at the maximum length is valid")
    func titleAtMaximumIsValid() {
        let title = String(repeating: "A", count: TaskTitleValidator.maxLength)
        #expect(TaskTitleValidator.isValid(title) == true)
    }

    @Test("Title above the maximum length is invalid")
    func titleAboveMaximumIsInvalid() {
        let title = String(repeating: "A", count: TaskTitleValidator.maxLength + 1)
        #expect(TaskTitleValidator.issue(in: title) == .tooLong(maximum: TaskTitleValidator.maxLength))
    }

    @Test("Leading and trailing spaces are ignored")
    func titleIgnoresOuterSpaces() {
        #expect(TaskTitleValidator.isValid("  Leaf  ") == true)
    }

    @Test("Portuguese accents, ç and digits are valid")
    func portugueseAndDigitsAreValid() {
        #expect(TaskTitleValidator.isValid("Lavar a louça às 18"))
        #expect(TaskTitleValidator.isValid("Tirar pó da estante"))
    }

    @Test("Special characters are invalid")
    func specialCharactersAreInvalid() {
        #expect(TaskTitleValidator.issue(in: "Lavar #louça") == .invalidCharacters)
        #expect(TaskTitleValidator.issue(in: "Varrer!") == .invalidCharacters)
    }

    @Test("Up to 2 emojis with text are valid")
    func twoEmojisWithTextAreValid() {
        #expect(TaskTitleValidator.isValid("Regar plantas 🌱💧"))
    }

    @Test("More than 2 emojis are invalid")
    func threeEmojisAreInvalid() {
        #expect(TaskTitleValidator.issue(in: "Regar 🌱💧🌻") == .tooManyEmojis(maximum: 2))
    }

    @Test("Emojis without enough letters are invalid")
    func emojisNeedText() {
        #expect(TaskTitleValidator.issue(in: "🧹🧽") == .tooFewLetters(minimum: 3))
        #expect(TaskTitleValidator.issue(in: "ok 🧹") == .tooFewLetters(minimum: 3))
    }

    @Test("Blocked terms are invalid")
    func blockedTermsAreInvalid() {
        #expect(TaskTitleValidator.issue(in: "Esconder a maconha") == .blockedTerm)
    }

    @Test("Normalized title has single spaces and no outer spaces")
    func normalizedCollapsesSpaces() {
        #expect(TaskTitleValidator.normalized("  Lavar    a   louça ") == "Lavar a louça")
    }
}
