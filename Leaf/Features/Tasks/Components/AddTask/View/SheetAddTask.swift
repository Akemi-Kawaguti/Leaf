//
//  SheetAddTask.swift
//  Leaf
//
//  Created by Mirella Bransford Lourenço on 07/12/26.
//

import SwiftUI
import CloudKit

struct SheetAddTask: View {

    @Environment(\.dismiss) private var dismiss

    @State private var editor: TaskEditorViewModel
    @State private var repeatsTask: Bool
    @State private var confirmDelete = false
    @State private var isDeleting = false
    @State private var deleteFailed = false

    private let isEditing: Bool
    private let onSaved: () -> Void
    private let onDelete: (() async -> Bool)?

    private let weekdays = ["S", "T", "Q", "Q", "S", "S", "D"]
    private let weekdayValues: [WeekDay] = [
        .monday, .tuesday, .wednesday, .thursday, .friday, .saturday, .sunday
    ]

    init(
        repository: any TaskRepositoryProtocol = CloudKitTaskRepository(),
        task: CKRecord? = nil,
        onDelete: (() async -> Bool)? = nil,
        onSaved: @escaping () -> Void = {}
    ) {
        let model = TaskEditorViewModel(repository: repository, task: task)
        _editor = State(initialValue: model)
        _repeatsTask = State(initialValue: !model.repeatDays.isEmpty)
        self.isEditing = task != nil
        self.onDelete = onDelete
        self.onSaved = onSaved
    }

    private var isTitleInvalid: Bool {
        let count = editor.title.trimmingCharacters(in: .whitespacesAndNewlines).count
        return !(3...50).contains(count)
    }

    private var isScheduled: Bool {
        editor.scheduledDate != nil
    }

    private var scheduleBinding: Binding<Bool> {
        Binding(
            get: { editor.scheduledDate != nil },
            set: { enabled in
                editor.scheduledDate = enabled ? (editor.scheduledDate ?? .now) : nil
            }
        )
    }

    private var dateBinding: Binding<Date> {
        Binding(
            get: { editor.scheduledDate ?? .now },
            set: { editor.scheduledDate = $0 }
        )
    }

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 16) {
                    TaskTextField(
                        text: $editor.title,
                        placeholder: "Título"
                    )

                    iconSection
                    schedulingSection
                    recurrenceSection
                    prioritySection
                    
                    if let error = editor.saveError {
                        Text(error.localizedDescription)
                            .font(.footnote)
                            .foregroundStyle(.red)
                    }

                    if let onDelete {
                        Button("Deletar tarefa", role: .destructive) {
                            confirmDelete = true
                        }
                        .disabled(editor.isSaving || isDeleting)
                        .confirmationDialog(
                            "Deletar esta tarefa?",
                            isPresented: $confirmDelete,
                            titleVisibility: .visible
                        ) {
                            Button("Deletar", role: .destructive) {
                                guard !isDeleting, !editor.isSaving else { return }

                                isDeleting = true
                                deleteFailed = false

                                Task {
                                    let deleted = await onDelete()
                                    isDeleting = false

                                    if !deleted {
                                        deleteFailed = true
                                    }
                                }
                            }

                            Button("Cancelar", role: .cancel) {}
                        }
                    }

                    if deleteFailed {
                        Text("Não foi possível excluir a tarefa.")
                            .font(.footnote)
                            .foregroundStyle(.red)
                    }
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
                    title: isEditing ? "Editar Tarefa" : "Nova Tarefa",
                    isConfirmDisabled: isTitleInvalid || !editor.canSave || isDeleting || (repeatsTask && editor.repeatDays.isEmpty)
                )
            }
        }
    }

    private var iconSection: some View {
        let options = [
            ("Varrer", "Sweeping"),
            ("Louça", "Dish"),
            ("Roupa", "Laundry"),
            ("Limpeza", "Cleaning"),
            ("Tirar pó", "Dusting"),
            ("Cozinhar", "Cooking"),
            ("Pet", "Pet"),
            ("Lixo", "Trash")
        ]

        return VStack(alignment: .leading, spacing: 10) {
            sectionTitle("Ícone da Tarefa")

            LazyVGrid(
                columns: Array(repeating: GridItem(.flexible()), count: 4),
                spacing: 8
            ) {
                ForEach(options, id: \.1) { option in
                    Button(option.0) {
                        editor.iconKey = option.1
                    }
                    .buttonStyle(.bordered)
                    .tint(editor.iconKey == option.1 ? .accentColor : .secondary)
                }
            }
        }
    }

    private var schedulingSection: some View {
        VStack(spacing: 10) {
            OptionToggle(
                text: "Agendar Tarefa",
                isOn: scheduleBinding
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
                        selection: dateBinding,
                        displayedComponents: .date
                    )
                    .labelsHidden()
                    .datePickerStyle(.compact)
                    .environment(\.locale, Locale(identifier: "pt_BR"))
                    .fixedSize()

                    DatePicker(
                        "",
                        selection: dateBinding,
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
                    isOn: Binding(
                        get: { repeatsTask },
                        set: { enabled in
                            repeatsTask = enabled
                            if !enabled {
                                editor.repeatDays.removeAll()
                            }
                        }
                    )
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
                let weekday = weekdayValues[index]

                Button {
                    if editor.repeatDays.contains(weekday) {
                        editor.repeatDays.remove(weekday)
                    } else {
                        editor.repeatDays.insert(weekday)
                    }
                } label: {
                    Text(day)
                        .font(.system(size: 16, weight: .medium))
                        .foregroundStyle(.primary)
                        .frame(width: 40, height: 40)
                        .background {
                            Circle()
                                .fill(
                                    editor.repeatDays.contains(weekday)
                                    ? Color("AccentColor")
                                    : Color.gray.opacity(0.3)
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
                isOn: $editor.isPriority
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
        guard !isTitleInvalid, !isDeleting else { return }

        Task {
            if await editor.save() {
                onSaved()
                dismiss()
            }
        }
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
