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
    }

    @Test("Title with only spaces is invalid")
    func titleWithOnlySpacesIsInvalid() {
        #expect(TaskTitleValidator.isValid("   ") == false)
    }

    @Test("Title with less than 3 characters is invalid")
    func titleBelowMinimumIsInvalid() {
        #expect(TaskTitleValidator.isValid("AB") == false)
    }

    @Test("Title with exactly 3 characters is valid")
    func titleAtMinimumIsValid() {
        #expect(TaskTitleValidator.isValid("ABC") == true)
    }

    @Test("Title with exactly 50 characters is valid")
    func titleAtMaximumIsValid() {
        let title = String(repeating: "A", count: 50)

        #expect(TaskTitleValidator.isValid(title) == true)
    }

    @Test("Title with more than 50 characters is invalid")
    func titleAboveMaximumIsInvalid() {
        let title = String(repeating: "A", count: 51)

        #expect(TaskTitleValidator.isValid(title) == false)
    }

    @Test("Leading and trailing spaces are ignored")
    func titleIgnoresOuterSpaces() {
        #expect(TaskTitleValidator.isValid("  Leaf  ") == true)
    }
}

