//
//  Download.swift
//  Leaf
//
//  Created by Tais Akemi Kawaguti on 02/12/26.
//

// MARK: DADOS MOCK MUDAR!!!!

import Foundation

struct Download: Identifiable {
    let id = UUID()
    let date: Date
    let value: Int
    var isAnimated: Bool = false

    static let mockData: [Download] = [
        .init(date: .from(year: 2026, month: 1, day: 1), value: 12000),
        .init(date: .from(year: 2026, month: 2, day: 1), value: 19200),
        .init(date: .from(year: 2026, month: 3, day: 1), value: 32453),
        .init(date: .from(year: 2026, month: 4, day: 1), value: 42345),
        .init(date: .from(year: 2026, month: 5, day: 1), value: 55000),
        .init(date: .from(year: 2026, month: 6, day: 1), value: 45320),
        .init(date: .from(year: 2026, month: 7, day: 1), value: 33000)
    ]
}
