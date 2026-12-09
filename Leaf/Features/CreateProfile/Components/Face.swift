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
    ///
    /// This is the Leafmoji, used on regular screens (profile, members, filters).
    var assetName: String { rawValue }

    /// The name of the post-it version of the avatar (the `PostItFaces` assets).
    ///
    /// Use it for the avatar drawn inside a post-it, such as the task cards. Avatar N
    /// matches PostItFaces N. The first asset is named `PostItFace 1` (singular);
    /// if you rename it to `PostItFaces 1` in the asset catalog, drop the special case.
    var postItAssetName: String {
        let number = (Face.allCases.firstIndex(of: self) ?? 0) + 1
        return number == 1 ? "PostItFace 1" : "PostItFaces \(number)"
    }

    /// The post-it asset name for a stored avatar value (for example `"Avatar5"`).
    ///
    /// Unknown values fall back to Avatar1, like ``ResidentProfile/face``.
    static func postItAssetName(forAvatar avatar: String) -> String {
        (Face(rawValue: avatar) ?? .avatar1).postItAssetName
    }

    /// The post-it color asset that matches the avatar's fixed color.
    ///
    /// This is the value stored in ``ResidentProfile/color``. The task cards on
    /// Home and Tasks read it, so a resident's tasks show the same color as
    /// their avatar.
    ///
    /// The avatars repeat six colors in this order: Avatar1 is yellow, Avatar2
    /// purple, Avatar3 green, Avatar4 blue, Avatar5 pink and Avatar6 orange,
    /// then Avatar7 is yellow again, and so on. If an avatar is added or
    /// recolored in the assets, update this table.
    var postItColor: String {
        let colors = [
            "postItYellow",
            "postItPurple",
            "postItGreen",
            "postItBlue",
            "postItPink",
            "postItOrange"
        ]

        let position = Face.allCases.firstIndex(of: self) ?? 0
        return colors[position % colors.count]
    }
}
