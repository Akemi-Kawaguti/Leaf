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

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 8), count: 5)
    private let facesPerPage = 10

    /// All avatars, split into pages.
    private var pages: [[Face]] {
        stride(from: 0, to: Face.allCases.count, by: facesPerPage).map {
            Array(Face.allCases[$0..<min($0 + facesPerPage, Face.allCases.count)])
        }
    }

    var body: some View {
        VStack(spacing: 10) {
            ScrollView(.horizontal) {
                LazyHStack(spacing: 0) {
                    ForEach(pages.indices, id: \.self) { index in
                        LazyVGrid(columns: columns, spacing: 28) {
                            ForEach(pages[index]) { face in
                                faceButton(face)
                            }
                        }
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
    private func faceButton(_ face: Face) -> some View {
        let isSelected = selectedFace == face

        return Button {
            selectedFace = face
        } label: {
            ZStack {
                if isSelected {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .strokeBorder(Color("AccentColor"), lineWidth: 2)
                        .padding(2)
                }

                Image(face.rawValue)
                    .resizable()
                    .scaledToFit()
                    .padding(7)
            }
            .frame(maxWidth: .infinity)
            .aspectRatio(1, contentMode: .fit)
            .contentShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .clipped()
            .animation(.easeInOut(duration: 0.2), value: selectedFace)
        }
        .buttonStyle(.plain)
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

#Preview {
    FaceOptions(selectedFace: .constant(.avatar1))
        .padding()
}
