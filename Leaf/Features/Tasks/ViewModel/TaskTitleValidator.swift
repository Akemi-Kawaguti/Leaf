//
//  TaskTitleValidator.swift
//  Leaf
//
//  Created by Mirella Bransford Lourenço on 08/12/26.
//

import Foundation

enum TaskTitleValidator {

    static let minLength = 3
    static let maxLength = 50

    static func isValid(_ title: String) -> Bool {
        let trimmedTitle = title.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        return (minLength...maxLength).contains(trimmedTitle.count)
    }
}

