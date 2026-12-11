//
//  SheetTaskDetail.swift
//  Leaf
//
//  Created by Mirella Bransford Lourenço on 08/12/26.
//

import SwiftUI

/// A sheet that shows a task, with buttons to edit and complete it.
///
/// The buttons appear only when ``canManage`` is `true`, and the complete
/// button only while the task is not completed.
struct SheetTaskDetail: View {
    
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) var colorScheme
    
    /// The task to show.
    let task: TaskCardData
    
    /// Whether the current user can edit and complete the task.
    var canManage = true
    /// Whether an operation on the task is in progress. Disables the buttons.
    var isBusy = false
    /// A message describing the last failed operation.
    var errorMessage: String?
    
    /// Called when the user taps the edit button.
    var onEdit: () -> Void = {}
    /// Called when the user taps the button to complete the task.
    var onComplete: () -> Void = {}
    
    private let cornerRadius: CGFloat = 22
    
    /// The task details and the button to complete it.
    var body: some View {
        
        NavigationStack {
            
            VStack(spacing: 20) {
                
                
                VStack(alignment: .leading, spacing: 12) {
                    Text(task.title)
                        .font(.custom("Grandstander", size: 16))
                        .foregroundStyle(colorScheme == .dark ? Color.white : Color.black)
                        .lineLimit(2)

                    Text(task.date)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(colorScheme == .dark ? Color.white : Color.black)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(colorScheme == .light ? Color.white.opacity(0.55) : Color.black.opacity(0.55))
                        .clipShape(Capsule())

                    Spacer(minLength: 0)

                    HStack(alignment: .bottom) {

                        TaskIconView(key: task.icon)
                            .frame(width: 90, height: 80)
                            .opacity(0.65)

                        Spacer()

                        VStack(spacing: 2) {
                            Image(Face.postItAssetName(forAvatar: task.memberAvatar))
                                .resizable()
                                .scaledToFit()
                                .frame(width: 36, height: 36)

                            Text(task.memberName)
                                .font(.custom("Grandstander", size: 10))
                                .foregroundStyle(colorScheme == .dark ? Color.white : Color.black)
                                .lineLimit(1)
                        }
                    }
                }
                .padding(16)
                .frame(width: 232, height: 232)
                .background(Color(task.memberColor))
                .clipShape(
                    RoundedRectangle(cornerRadius: cornerRadius)
                )
                .shadow(
                    color: .black.opacity(0.12),
                    radius: 12,
                    y: 5
                )
                
                Spacer(minLength: 0)
                
                
                if let errorMessage {
                    Text(errorMessage)
                        .font(.footnote)
                        .foregroundStyle(.red)
                }

                if canManage && !task.isCompleted {
                    Button(action: onComplete) {
                        HStack(spacing: 8) {
                            if isBusy {
                                ProgressView()
                                    .controlSize(.small)
                                    .tint(.white)
                            }

                            Text(isBusy ? "Concluindo…" : "Concluir tarefa")
                                .font(.system(size: 14, weight: .medium))
                        }
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 40)
                        .glassEffect(
                            .regular.tint(Color("AccentColor")),
                            in: Capsule()
                        )
                    }
                    .buttonStyle(.plain)
                    .frame(width: 298, height: 40)
                    .disabled(isBusy)
                    .accessibilityLabel(isBusy ? "Concluindo tarefa" : "Concluir tarefa")
                }
            }
            .padding(.horizontal, 24)
            .padding(.top, 16)
            .padding(.bottom, 24)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color(.systemBackground))
            
            
            .toolbar {
                
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close) {
                        dismiss()
                    }
                }
                
                ToolbarItem(placement: .principal) {
                    Text(task.title)
                        .font(.headline)
                        .lineLimit(1)
                }
                
                ToolbarItem(placement: .confirmationAction) {
                    if canManage {
                        Button(action: onEdit) {
                            Image(systemName: "pencil")
                        }
                        .buttonStyle(.glassProminent)
                        .tint(Color("AccentColor"))
                        .disabled(isBusy)
                    }
                }
            }
        }
    }
}

#Preview {
    SheetTaskDetail(
        task: TaskCardData(
            title: "Lavar a louça",
            date: "13 dez. 2026",
            icon: "Dish",
            memberName: "Mirella",
            memberAvatar: "Avatar5",
            memberColor: "postItPink"
        )
    )
    .presentationDetents([.medium])
    .presentationDragIndicator(.hidden)
}
