//
//  SheetAddTask.swift
//  Leaf
//
//  Created by Mirella Bransford Lourenço on 07/12/26.
//

import SwiftUI

struct SheetAddTask: View {

    @Environment(\.dismiss) private var dismiss

    @State private var taskTitle = ""
    @State private var isScheduled = false
    @State private var isPriority = false
    @State private var repeatsTask = false

    private var isTitleEmpty: Bool {
        taskTitle.trimmingCharacters(in: .whitespaces).isEmpty
    }

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 16) {

                    TaskTextField(
                        text: $taskTitle,
                        placeholder: "Título"
                    )

                    iconSection

                    OptionToggle(
                        text: "Agendar Tarefa",
                        isOn: $isScheduled
                    )
                    .toggleContainerStyle()

                    prioritySection

                    recurrenceSection
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 24)
            }
            .background(Color(.systemBackground))
            .toolbar {
                SheetsToolbar(
                    onConfirm: { saveTask() },
                    onClose: { dismiss() },
                    title: "Nova Tarefa",
                    isConfirmDisabled: isTitleEmpty
                )
            }
        }
    }


    private var iconSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionTitle("Ícone da Tarefa")

            RoundedRectangle(cornerRadius: 26)
                .fill(Color(.systemGray6))
                .frame(height: 188)
        }
    }


    private var prioritySection: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionTitle("Prioridade")

            OptionToggle(
                text: "Tarefa prioritária",
                isOn: $isPriority
            )
            .toggleContainerStyle()
        }
    }


    private var recurrenceSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionTitle("Recorrência")

            OptionToggle(
                text: "Repetir tarefa",
                isOn: $repeatsTask
            )
            .toggleContainerStyle()
        }
    }


    private func sectionTitle(_ title: String) -> some View {
        Text(title)
            .font(.system(size: 14, weight: .semibold))
            .foregroundStyle(.secondary)
    }


    private func saveTask() {
        print("Título: \(taskTitle)")
        print("Agendada: \(isScheduled)")
        print("Prioridade: \(isPriority)")
        print("Recorrência: \(repeatsTask)")

        dismiss()
    }
}


struct SheetsToolbar: ToolbarContent {
    let onConfirm: () -> Void
    let onClose: () -> Void
    let title: String
    var isConfirmDisabled: Bool = false

    var body: some ToolbarContent {
        ToolbarItem(placement: .cancellationAction) {
            Button(role: .close, action: onClose)
        }

        ToolbarItem(placement: .principal) {
            Text(title).font(.headline)
        }

        ToolbarItem(placement: .confirmationAction) {
            Button(role: .confirm) {
                guard !isConfirmDisabled else { return }
                onConfirm()
            }
            .buttonStyle(.glassProminent)
            .tint(Color("AccentColor"))
            .opacity(isConfirmDisabled ? 0.5 : 1)
        }
    }
}

private extension View {
    func toggleContainerStyle() -> some View {
        self
            .padding(.horizontal, 16)
            .frame(height: 52)
            .background(Color(.systemGray6))
            .clipShape(Capsule())
    }
}

#Preview {
    SheetAddTask()
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
}
