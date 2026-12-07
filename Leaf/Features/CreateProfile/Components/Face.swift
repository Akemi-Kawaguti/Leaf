//
//  Face.swift
//  Leaf
//
//  Created by Tais Akemi Kawaguti on 02/12/26.
//

import Foundation

struct Face: Identifiable, Hashable {
    let index: Int
    let assetName: String

    var id: String { assetName }

    static let totalCount = 30
    static let prefix = "Avatar" 

    static let allCases: [Face] = (1...totalCount).map { number in
        Face(index: number, assetName: "\(prefix)\(number)")
    }

    static var avatar1: Face { allCases[0] }
}
