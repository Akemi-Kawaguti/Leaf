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
    /// Avatar 1, with the yellow post-it color.
    case avatar1 = "Avatar1"
    /// Avatar 2, with the purple post-it color.
    case avatar2 = "Avatar2"
    /// Avatar 3, with the green post-it color.
    case avatar3 = "Avatar3"
    /// Avatar 4, with the blue post-it color.
    case avatar4 = "Avatar4"
    /// Avatar 5, with the pink post-it color.
    case avatar5 = "Avatar5"
    /// Avatar 6, with the orange post-it color.
    case avatar6 = "Avatar6"
    /// Avatar 7, with the yellow post-it color.
    case avatar7 = "Avatar7"
    /// Avatar 8, with the purple post-it color.
    case avatar8 = "Avatar8"
    /// Avatar 9, with the green post-it color.
    case avatar9 = "Avatar9"
    /// Avatar 10, with the blue post-it color.
    case avatar10 = "Avatar10"
    /// Avatar 11, with the pink post-it color.
    case avatar11 = "Avatar11"
    /// Avatar 12, with the orange post-it color.
    case avatar12 = "Avatar12"
    /// Avatar 13, with the yellow post-it color.
    case avatar13 = "Avatar13"
    /// Avatar 14, with the purple post-it color.
    case avatar14 = "Avatar14"
    /// Avatar 15, with the green post-it color.
    case avatar15 = "Avatar15"
    /// Avatar 16, with the blue post-it color.
    case avatar16 = "Avatar16"
    /// Avatar 17, with the pink post-it color.
    case avatar17 = "Avatar17"
    /// Avatar 18, with the orange post-it color.
    case avatar18 = "Avatar18"
    /// Avatar 19, with the yellow post-it color.
    case avatar19 = "Avatar19"
    /// Avatar 20, with the purple post-it color.
    case avatar20 = "Avatar20"
    /// Avatar 21, with the green post-it color.
    case avatar21 = "Avatar21"
    /// Avatar 22, with the blue post-it color.
    case avatar22 = "Avatar22"
    /// Avatar 23, with the pink post-it color.
    case avatar23 = "Avatar23"
    /// Avatar 24, with the orange post-it color.
    case avatar24 = "Avatar24"
    /// Avatar 25, with the yellow post-it color.
    case avatar25 = "Avatar25"
    /// Avatar 26, with the purple post-it color.
    case avatar26 = "Avatar26"
    /// Avatar 27, with the green post-it color.
    case avatar27 = "Avatar27"
    /// Avatar 28, with the blue post-it color.
    case avatar28 = "Avatar28"
    /// Avatar 29, with the pink post-it color.
    case avatar29 = "Avatar29"
    /// Avatar 30, with the orange post-it color.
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
