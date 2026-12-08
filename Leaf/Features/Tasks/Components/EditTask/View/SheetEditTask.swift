//
//  SheetEditTask.swift
//  Leaf
//
//  Created by Mirella Bransford Lourenço on 07/12/26.
//

import SwiftUI

struct SheetEditTask: View {

    @Environment(\.dismiss) private var dismiss

    private let task: TaskCardData?
    private let onSave: (TaskCardData) -> Void

    @State private var taskTitle: String
    @State private var isPriority: Bool

    @State private var isScheduled = true
    @State private var scheduledDate = Date()
    @State private var repeatsTask = true
    @State private var selectedDays: Set<Int> = [1, 5]

    private let weekdays = ["S", "T", "Q", "Q", "S", "S", "D"]

    private let minTitleLength = 3
    private let maxTitleLength = 50

    init(
        task: TaskCardData? = nil,
        onSave: @escaping (TaskCardData) -> Void = { _ in }
    ) {
        self.task = task
        self.onSave = onSave

        _taskTitle = State(initialValue: task?.title ?? "")
        _isPriority = State(initialValue: task?.isPriority ?? false)
    }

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
                    deleteButton
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 16)
                .padding(.bottom, 24)
            }
            .background(Color(.systemBackground))
            .toolbar {
                SheetsToolbar(
                    onConfirm: saveTask,
                    onClose: {
                        dismiss()
                    },
                    title: "Editar Tarefa",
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
                .frame(maxWidth: .infinity)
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
            .padding(.horizontal, 16)
            .frame(height: 68)
            .background(Color(.systemGray5))
            .clipShape(Capsule())
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var deleteButton: some View {
        DestructiveButton(
            text: "Deletar Tarefa",
            action: {
                deleteTask()
            }
        )
        .padding(.top, 8)
    }

    private func sectionTitle(_ title: String) -> some View {
        Text(title)
            .font(.system(size: 14, weight: .semibold))
            .foregroundStyle(.secondary)
    }

    private func saveTask() {
        guard !isTitleInvalid else { return }
        guard let task else {
            dismiss()
            return
        }

        let updatedTask = TaskCardData(
            title: trimmedTitle,
            date: task.date,
            icon: task.icon,
            memberName: task.memberName,
            memberAvatar: task.memberAvatar,
            memberColor: task.memberColor,
            isPriority: isPriority,
            isCompleted: task.isCompleted
        )

        onSave(updatedTask)
        dismiss()
    }

    private func deleteTask() {
        print("Deletar tarefa: \(trimmedTitle)")
        dismiss()
    }
}

#Preview {
    SheetEditTask()
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
}
