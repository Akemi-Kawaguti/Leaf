//
//  ResidentNameValidator.swift
//  Leaf
//

import Foundation

/// Validates resident names with the rules in ``TextFieldRules/residentName``.
///
/// A valid name:
/// - Has 2 to 20 characters, ignoring spaces at the start and end.
/// - Uses only letters, Portuguese accents and single spaces. Digits aren't accepted.
/// - Has at most 2 emojis. A name with an emoji needs at least 3 letters.
/// - Doesn't mention drugs, crimes or weapons. See ``BlockedTermsFilter``.
nonisolated enum ResidentNameValidator {
    /// The rules applied to resident names.
    static let rules = TextFieldRules.residentName

    /// The maximum number of characters. Each emoji counts as one.
    static let maxLength = rules.maxLength

    /// Whether the name can be saved.
    static func isValid(_ name: String) -> Bool {
        issue(in: name) == nil
    }

    /// The first reason why the name can't be saved, or `nil` if it is valid.
    static func issue(in name: String) -> TextValidationIssue? {
        TextContentValidator.issue(in: name, rules: rules)
    }

    /// Cleans the name while the user types. See ``TextContentValidator/sanitize(_:rules:)``.
    static func sanitize(_ name: String) -> String {
        TextContentValidator.sanitize(name, rules: rules)
    }

    /// The name to save: trimmed, with single spaces between words.
    static func normalized(_ name: String) -> String {
        TextContentValidator.normalized(name)
    }
}
