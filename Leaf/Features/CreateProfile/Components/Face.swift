//
//  Face.swift
//  Leaf
//
//  Created by Tais Akemi Kawaguti on 02/12/26.
//

import Foundation

enum Face: String, CaseIterable, Identifiable {
    case avatar1 = "Avatar1"
    case avatar2 = "Avatar2"
    case avatar3 = "Avatar3"
    case avatar4 = "Avatar4"
    case avatar5 = "Avatar5"
    case avatar6 = "Avatar6"
    case avatar7 = "Avatar7"
    case avatar8 = "Avatar8"
    case avatar9 = "Avatar9"
    case avatar10 = "Avatar10"

    var id: String { rawValue }
}
