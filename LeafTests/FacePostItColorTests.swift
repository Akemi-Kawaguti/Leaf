//
//  FacePostItColorTests.swift
//  LeafTests
//
//  Created by Tais Akemi Kawaguti on 09/12/26.
//

import Testing
import UIKit
@testable import Leaf

@MainActor
@Suite("Avatar and post-it color")
struct FacePostItColorTests {

    @Test("every avatar maps to an existing post-it color asset")
    func everyFaceHasAColorAsset() {
        for face in Face.allCases {
            #expect(
                UIColor(named: face.postItColor) != nil,
                "Missing color asset \(face.postItColor) for \(face.rawValue)"
            )
        }
    }

    @Test("the colors follow the avatar order in the assets")
    func colorsFollowAssetOrder() {
        #expect(Face.avatar1.postItColor == "postItYellow")
        #expect(Face.avatar2.postItColor == "postItPurple")
        #expect(Face.avatar3.postItColor == "postItGreen")
        #expect(Face.avatar4.postItColor == "postItBlue")
        #expect(Face.avatar5.postItColor == "postItPink")
        #expect(Face.avatar6.postItColor == "postItOrange")
        #expect(Face.avatar7.postItColor == "postItYellow")
        #expect(Face.avatar30.postItColor == "postItOrange")
    }

    @Test("choosing an avatar on the draft sets avatar and color together")
    func draftColorFollowsAvatar() {
        var draft = OnboardingDraft()

        draft.profileFace = .avatar4
        #expect(draft.resident.avatar == "Avatar4")
        #expect(draft.resident.color == "postItBlue")

        draft.profileFace = .avatar5
        #expect(draft.resident.color == "postItPink")
    }
}
