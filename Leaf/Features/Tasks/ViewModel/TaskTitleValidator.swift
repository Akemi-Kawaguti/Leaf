//
//  TaskTitleValidator.swift
//  Leaf
//
//  Created by Mirella Bransford Lourenço on 08/12/26.
//

import Foundation

/// Validates task titles with the rules in ``TextFieldRules/taskTitle``.
///
/// A valid title:
/// - Has 3 to 30 characters, ignoring spaces at the start and end.
/// - Uses only letters, Portuguese accents, digits and single spaces.
/// - Has at most 2 emojis, and at least 3 letters.
/// - Doesn't mention drugs, crimes or weapons. See ``BlockedTermsFilter``.
nonisolated enum TaskTitleValidator {
    /// The rules applied to task titles.
    static let rules = TextFieldRules.taskTitle

    /// The minimum number of letters.
    static let minLength = rules.minLetters
    /// The maximum number of characters. Each emoji counts as one.
    static let maxLength = rules.maxLength

    /// Whether the title can be saved.
    static func isValid(_ title: String) -> Bool {
        issue(in: title) == nil
    }

    /// The first reason why the title can't be saved, or `nil` if it is valid.
    static func issue(in title: String) -> TextValidationIssue? {
        TextContentValidator.issue(in: title, rules: rules)
    }

    /// Cleans the title while the user types. See ``TextContentValidator/sanitize(_:rules:)``.
    static func sanitize(_ title: String) -> String {
        TextContentValidator.sanitize(title, rules: rules)
    }

    /// The title to save: trimmed, with single spaces between words.
    static func normalized(_ title: String) -> String {
        TextContentValidator.normalized(title)
    }
}
