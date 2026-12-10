//
//  TaskIconView.swift
//  Leaf
//
//  Created by João Cláudio dos Santos Souza on 09/12/26.
//

import SwiftUI

enum TaskIconChoice: String, CaseIterable, Identifiable {
    case general = "House"
    case sweep = "Sweeping"
    case dishes = "Dish"
    case laundry = "Laundry"
    case cleaning = "Cleaning"
    case dust = "Dusting"
    case cooking = "Cooking"
    case pet = "Pet"
    case plants = "Plant"
    case market = "Market"
    case cleaningProducts = "Cleaning products"
    case maintenance = "Maintence"

    var id: String { rawValue }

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

    static func matching(_ key: String) -> Self? {
        Self(rawValue: key) ?? allCases.first { $0.assetName == key }
    }
}

struct TaskIconView: View {
    let key: String

    var body: some View {
        Image(TaskIconChoice.matching(key)?.assetName ?? key)
            .resizable()
            .scaledToFit()
    }
}
