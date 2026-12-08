//
//  SheetTaskDetail.swift
//  Leaf
//
//  Created by Mirella Bransford Lourenço on 08/12/26.
//

import SwiftUI

struct SheetTaskDetail: View {
    
    @Environment(\.dismiss) private var dismiss
    
    let task: TaskCardData
    
    var canManage = true
    var isBusy = false
    var errorMessage: String?
    
    var onEdit: () -> Void = {}
    var onComplete: () -> Void = {}
    
    private let cornerRadius: CGFloat = 22
    
    var body: some View {
        
        NavigationStack {
            
            VStack(spacing: 20) {
                
                
                VStack(alignment: .leading, spacing: 12) {
                    
                    Text("Tarefa")
                        .font(.system(size: 16, weight: .medium))
                    
                    Text(task.date)
                        .font(.system(size: 13, weight: .medium))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(
                            .white.opacity(0.65),
                            in: Capsule()
                        )
                    
                    Spacer(minLength: 0)
                    
                    HStack(alignment: .bottom) {
                        
                        Image(task.icon)
                            .resizable()
                            .scaledToFit()
                            .frame(width: 90, height: 85)
                            .opacity(0.65)
                        
                        Spacer()
                        
                        VStack(spacing: 3) {
                            
                            Image(task.memberAvatar)
                                .resizable()
                                .scaledToFit()
                                .frame(width: 38, height: 38)
                            
                            Text(task.memberName)
                                .font(.system(size: 10, weight: .medium))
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
                    ComponentButton(textButton: "Concluir tarefa") {
                        onComplete()
                    }
                    .disabled(isBusy)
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
            memberColor: "postItPink",
            isPriority: true
        )
    )
    .presentationDetents([.medium])
    .presentationDragIndicator(.hidden)
}
