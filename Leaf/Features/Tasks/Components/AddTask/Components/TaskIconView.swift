//
//  TaskIconView.swift
//  Leaf
//
//  Created by João Cláudio dos Santos Souza on 09/12/26.
//

import SwiftUI

/// The icons a task can have.
///
/// The raw value is the key stored in the task record.
enum TaskIconChoice: String, CaseIterable, Identifiable {
    /// A general task.
    case general = "House"
    /// Sweeping.
    case sweep = "Sweeping"
    /// Washing dishes.
    case dishes = "Dish"
    /// Laundry.
    case laundry = "Laundry"
    /// Cleaning.
    case cleaning = "Cleaning"
    /// Dusting.
    case dust = "Dusting"
    /// Cooking.
    case cooking = "Cooking"
    /// Pet care.
    case pet = "Pet"
    /// Plant care.
    case plants = "Plant"
    /// Shopping at the market.
    case market = "Market"
    /// Cleaning products.
    case cleaningProducts = "Cleaning products"
    /// Maintenance and repairs.
    case maintenance = "Maintence"

    /// The raw value, which identifies the icon.
    var id: String { rawValue }

    /// The name shown to the user, in Portuguese.
    var title: String {
        switch self {
        case .general: "Geral"
        case .sweep: "Varrer"
        case .dishes: "Louça"
        case .laundry: "Roupa"
        case .cleaning: "Limpeza"
        case .dust: "Tirar pó"
        case .cooking: "Cozinhar"
        case .pet: "Pet"
        case .plants: "Plantas"
        case .market: "Mercado"
        case .cleaningProducts: "Produtos"
        case .maintenance: "Reparos"
        }
    }

    /// The name of the image asset.
    var assetName: String {
        switch self {
        case .sweep: "Sweep"
        case .dishes: "Dishes"
        case .laundry: "Clothing"
        case .dust: "Dust"
        case .plants: "Plants"
        default: rawValue
        }
    }

    /// The icon for a stored key. It also accepts an asset name. Returns `nil` for an unknown key.
    static func matching(_ key: String) -> Self? {
        Self(rawValue: key) ?? allCases.first { $0.assetName == key }
    }
}

/// The image of a task icon.
struct TaskIconView: View {
    /// The stored icon key.
    let key: String

    /// The icon image.
    var body: some View {
        Image(TaskIconChoice.matching(key)?.assetName ?? key)
            .resizable()
            .scaledToFit()
    }
}
