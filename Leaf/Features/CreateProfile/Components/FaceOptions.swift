//
//  FaceOptions.swift
//  Leaf
//
//  Created by Tais Akemi Kawaguti on 02/12/26.
//

import SwiftUI

/// A paged grid of avatars, with page indicators, for choosing a ``Face``.
///
/// Each page shows ten avatars in two rows of five.
struct FaceOptions: View {
    @Environment(\.colorScheme) private var colorScheme
    /// The selected avatar.
    @Binding var selectedFace: Face
    @State private var currentPage: Int? = 0

    /// Five columns. The small gap lets each avatar fill almost the whole cell, which
    /// matches the size of the avatars in the prototype.
    private let columns = Array(repeating: GridItem(.flexible(), spacing: 6), count: 5)
    private let facesPerPage = 10

    /// All avatars, split into pages.
    private var pages: [[Face]] {
        stride(from: 0, to: Face.allCases.count, by: facesPerPage).map {
            Array(Face.allCases[$0..<min($0 + facesPerPage, Face.allCases.count)])
        }
    }

    /// The pages of avatars and the page indicators.
    var body: some View {
        VStack(spacing: 10) {
            ScrollView(.horizontal) {
                LazyHStack(spacing: 0) {
                    ForEach(pages.indices, id: \.self) { index in
                        LazyVGrid(columns: columns, spacing: 18) {
                            ForEach(pages[index]) { face in
                                faceButton(face)
                            }
                        }
                        // Room for the selection outline, which extends past the avatar,
                        // so the scroll view does not clip it.
                        .padding(4)
                        .containerRelativeFrame(.horizontal)
                        .id(index)
                    }
                }
                .scrollTargetLayout()
            }
            .scrollPosition(id: $currentPage)
            .scrollTargetBehavior(.paging)
            .scrollIndicators(.hidden)
            .fixedSize(horizontal: false, vertical: true)

            if pages.count > 1 {
                pageDots
            }
        }
    }

    /// A button that selects an avatar and outlines it when selected.
    ///
    /// The avatar fills the whole cell (no inner padding) and the outline is drawn a few
    /// points outside it, as in the prototype.
    private func faceButton(_ face: Face) -> some View {
        let isSelected = selectedFace == face

        return Button {
            selectedFace = face
        } label: {
            Image(face.assetName)
                .resizable()
                .scaledToFit()
                .frame(maxWidth: .infinity)
                .aspectRatio(1, contentMode: .fit)
                .overlay {
                    if isSelected {
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .strokeBorder(Color("AccentColor"), lineWidth: 2)
                            .padding(-3)
                    }
                }
                .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                .animation(.easeInOut(duration: 0.2), value: selectedFace)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(face.assetName)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    /// The page indicators, highlighting the visible page.
    private var pageDots: some View {
        HStack(spacing: 6) {
            ForEach(pages.indices, id: \.self) { index in
                Circle()
                    .fill(
                        index == (currentPage ?? 0)
                            ? Color("AccentColor")
                            : (colorScheme == .dark ? Color.gray.opacity(0.35) : Color.gray.opacity(0.15))
                    )
                    .frame(width: 8, height: 8)
                    .animation(.easeInOut(duration: 0.2), value: currentPage)
            }
        }
    }
}

#Preview("Como no protótipo") {
    // Avatar 3 selected and 16 pt of horizontal margin, like the profile screen.
    FaceOptions(selectedFace: .constant(.avatar3))
        .padding(.horizontal, 16)
}

#Preview("Escuro") {
    FaceOptions(selectedFace: .constant(.avatar3))
        .padding(.horizontal, 16)
        .preferredColorScheme(.dark)
}
