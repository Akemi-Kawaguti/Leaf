//
//  Face.swift
//  Leaf
//
//  Created by Tais Akemi Kawaguti on 02/12/26.
//

import Foundation

/// The avatar illustrations a resident can choose.
///
/// The raw value is the name of the image asset and is the value stored in
/// ``ResidentProfile/avatar``.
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
    case avatar11 = "Avatar11"
    case avatar12 = "Avatar12"
    case avatar13 = "Avatar13"
    case avatar14 = "Avatar14"
    case avatar15 = "Avatar15"
    case avatar16 = "Avatar16"
    case avatar17 = "Avatar17"
    case avatar18 = "Avatar18"
    case avatar19 = "Avatar19"
    case avatar20 = "Avatar20"
    case avatar21 = "Avatar21"
    case avatar22 = "Avatar22"
    case avatar23 = "Avatar23"
    case avatar24 = "Avatar24"
    case avatar25 = "Avatar25"
    case avatar26 = "Avatar26"
    case avatar27 = "Avatar27"
    case avatar28 = "Avatar28"
    case avatar29 = "Avatar29"
    case avatar30 = "Avatar30"

    /// The raw value, which identifies the avatar.
    var id: String { rawValue }
    /// The name of the image asset of the avatar.
    var assetName: String { rawValue }
}
