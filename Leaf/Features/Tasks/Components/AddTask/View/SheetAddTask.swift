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
    @State private var scheduledDate = Date()
    @State private var isPriority = false
    @State private var repeatsTask = false
    @State private var selectedDays: Set<Int> = []

    private let weekdays = ["S", "T", "Q", "Q", "S", "S", "D"]

    private let minTitleLength = 3
    private let maxTitleLength = 50

    private var trimmedTitle: String {
        taskTitle.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var isTitleInvalid: Bool {
        trimmedTitle.count < minTitleLength ||
        trimmedTitle.count > maxTitleLength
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
                    schedulingSection
                    recurrenceSection
                    prioritySection
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 16)
                .padding(.bottom, 24)
            }
            .background(Color(.systemBackground))
            .toolbar {
                SheetsToolbar(
                    onConfirm: { saveTask() },
                    onClose: { dismiss() },
                    title: "Nova Tarefa",
                    isConfirmDisabled: isTitleInvalid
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
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var schedulingSection: some View {
        VStack(spacing: 10) {
            OptionToggle(
                text: "Agendar Tarefa",
                isOn: $isScheduled
            )

            if isScheduled {
                Divider()
                    .overlay(Color(.systemGray3))

                HStack(spacing: 8) {
                    Text("Data")
                        .font(.system(size: 17))

                    Spacer(minLength: 4)

                    DatePicker(
                        "",
                        selection: $scheduledDate,
                        displayedComponents: .date
                    )
                    .labelsHidden()
                    .datePickerStyle(.compact)
                    .environment(\.locale, Locale(identifier: "pt_BR"))
                    .fixedSize()

                    DatePicker(
                        "",
                        selection: $scheduledDate,
                        displayedComponents: .hourAndMinute
                    )
                    .labelsHidden()
                    .datePickerStyle(.compact)
                    .environment(\.locale, Locale(identifier: "pt_BR"))
                    .fixedSize()
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity)
        .background(Color(.systemGray5))
        .clipShape(RoundedRectangle(cornerRadius: 26))
        .animation(.easeInOut(duration: 0.25), value: isScheduled)
    }

    private var recurrenceSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionTitle("Recorrência")

            VStack(spacing: 10) {
                OptionToggle(
                    text: "Repetir Tarefa",
                    isOn: $repeatsTask
                )

                if repeatsTask {
                    Divider()
                        .overlay(Color(.systemGray3))

                    weekdaySelector
                        .transition(
                            .opacity.combined(with: .move(edge: .top))
                        )
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity)
            .background(Color(.systemGray5))
            .clipShape(RoundedRectangle(cornerRadius: 26))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .animation(.easeInOut(duration: 0.25), value: repeatsTask)
    }

    private var weekdaySelector: some View {
        HStack(spacing: 4) {
            ForEach(Array(weekdays.enumerated()), id: \.offset) { index, day in
                Button {
                    if selectedDays.contains(index) {
                        selectedDays.remove(index)
                    } else {
                        selectedDays.insert(index)
                    }
                } label: {
                    Text(day)
                        .font(.system(size: 16, weight: .medium))
                        .foregroundStyle(.primary)
                        .frame(width: 40, height: 40)
                        .background {
                            Circle()
                                .fill(
                                    selectedDays.contains(index)
                                    ? Color("AccentColor")
                                    : Color(.systemGray4)
                                )
                        }
                }
                .buttonStyle(.plain)
                .frame(maxWidth: .infinity)
            }
        }
        .frame(maxWidth: .infinity)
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
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func sectionTitle(_ title: String) -> some View {
        Text(title)
            .font(.system(size: 14, weight: .semibold))
            .foregroundStyle(.secondary)
    }

    private func saveTask() {
        guard !isTitleInvalid else { return }

        print("Título: \(trimmedTitle)")
        print("Agendada: \(isScheduled)")
        print("Data: \(scheduledDate)")
        print("Prioridade: \(isPriority)")
        print("Recorrência: \(repeatsTask)")
        print("Dias selecionados: \(selectedDays.sorted())")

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
            Text(title)
                .font(.headline)
        }

        ToolbarItem(placement: .confirmationAction) {
            Button(role: .confirm) {
                guard !isConfirmDisabled else { return }
                onConfirm()
            }
            .buttonStyle(.glassProminent)
            .tint(Color("AccentColor"))
            .opacity(isConfirmDisabled ? 0.5 : 1)
            .disabled(isConfirmDisabled)
        }
    }
}

private extension View {

    func toggleContainerStyle() -> some View {
        self
            .padding(.horizontal, 16)
            .frame(height: 68)
            .background(Color(.systemGray5))
            .clipShape(Capsule())
    }
}

#Preview {
    SheetAddTask()
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
}
