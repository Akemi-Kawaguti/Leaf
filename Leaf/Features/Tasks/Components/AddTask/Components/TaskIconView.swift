//
//  TaskIconView.swift
//  Leaf
//
//  Created by João Cláudio dos Santos Souza on 09/12/26.
//

import SwiftUI

/// An icon available when creating or editing a household task.
enum TaskIconChoice: String, CaseIterable, Identifiable {
    case sweep = "Sweeping"
    case dishes = "Dish"
    case laundry = "Laundry"
    case cleaning = "Cleaning"
    case dust = "Dusting"
    case cooking = "Cooking"
    case pet = "Pet"
    case plants = "Plant"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .sweep: "Varrer"
        case .dishes: "Louça"
        case .laundry: "Roupa"
        case .cleaning: "Limpeza"
        case .dust: "Tirar Pó"
        case .cooking: "Cozinhar"
        case .pet: "Pet"
        case .plants: "Plantas"
        }
    }

    var assetName: String? {
        switch self {
        case .sweep: "Sweep"
        case .dishes: "Dishes"
        case .laundry: "Clothing"
        case .cleaning: "Cleaning"
        case .dust: "Dust"
        case .cooking: "Cooking"
        case .pet: "Pet"
        case .plants: "Plants"
        }
    }

    /// Accepts both the stored task key and the catalog name.
    static func matching(_ key: String) -> Self? {
        Self(rawValue: key) ?? allCases.first { $0.assetName == key }
    }
}

/// Displays a task icon using the key stored in the task record.
struct TaskIconView: View {
    let key: String

    var body: some View {
        if let choice = TaskIconChoice.matching(key) {
            if let assetName = choice.assetName {
                Image(assetName)
                    .resizable()
                    .scaledToFit()
            }
        } else {
            Image(key)
                .resizable()
                .scaledToFit()
        }
    }
}
