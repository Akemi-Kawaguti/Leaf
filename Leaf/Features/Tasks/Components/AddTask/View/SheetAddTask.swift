//
//  SheetAddTask.swift
//  Leaf
//
//  Created by Mirella Bransford Lourenço on 07/12/26.
//

import SwiftUI
import CloudKit

/// A sheet that creates a task, or edits an existing one.
///
/// The user enters a title of 3 to 50 characters, chooses an icon, and can
/// schedule the task, repeat it on weekdays and mark it as a priority. When
/// editing, the sheet can also delete the task.
struct SheetAddTask: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var editor: TaskEditorViewModel
    @State private var repeatsTask: Bool
    @State private var confirmDelete = false
    @State private var isDeleting = false
    @State private var deleteError: String?

    private let isEditing: Bool
    private let onSaved: () -> Void
    private let onDelete: (() async throws -> Bool)?

    private let weekdays = ["S", "T", "Q", "Q", "S", "S", "D"]

    private let weekdayValues: [WeekDay] = [
        .monday, .tuesday, .wednesday, .thursday,
        .friday, .saturday, .sunday
    ]

    private var weekdayNames: [String] {
        [
            "Segunda-feira", "Terça-feira", "Quarta-feira",
            "Quinta-feira", "Sexta-feira", "Sábado", "Domingo"
        ]
    }

    private var expansion: Animation? {
        reduceMotion ? nil : .easeInOut(duration: 0.25)
    }

    private var panel: Color { Color(uiColor: .systemGray5) }
    private var tile: Color { Color(uiColor: .systemGray4) }

    init(
        repository: any TaskRepositoryProtocol = CloudKitTaskRepository(),
        task: CKRecord? = nil,
        onDelete: (() async throws -> Bool)? = nil,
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
        let count = editor.title
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .count

        return !(3...50).contains(count)
    }

    private var canConfirm: Bool {
        !isTitleInvalid
            && editor.canSave
            && !isDeleting
            && (!repeatsTask || !editor.repeatDays.isEmpty)
    }

    private var isScheduled: Bool {
        editor.scheduledDate != nil
    }

    private var scheduleBinding: Binding<Bool> {
        Binding(
            get: { editor.scheduledDate != nil },
            set: { enabled in
                editor.scheduledDate = enabled
                    ? (editor.scheduledDate ?? .now)
                    : nil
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
            Form {
                Section {
                    TextField(
                        "Título",
                        text: $editor.title,
                        prompt: Text("Título").foregroundColor(.secondary)
                    )
                    .font(AppFont.body)
                    .textInputAutocapitalization(.sentences)
                    .submitLabel(.done)
                    .accessibilityLabel("Título da tarefa")
                    .listRowBackground(panel)
                }

                iconSection
                schedulingSection

                if isEditing {
                    recurrenceSection
                    prioritySection
                } else {
                    prioritySection
                    recurrenceSection
                }

                if let error = editor.saveError {
                    errorRow(error.leafMessage)
                }

                if let onDelete {
                    deleteSection(onDelete)
                }

                if let deleteError {
                    errorRow(deleteError)
                }
            }
            .formStyle(.grouped)
            .listSectionSpacing(16)
            .scrollContentBackground(.hidden)
            .background(Color(uiColor: .systemBackground))
            .contentMargins(.top, 8, for: .scrollContent)
            .scrollDismissesKeyboard(.interactively)
            .tint(.accentColor)
            .disabled(editor.isSaving || isDeleting)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                SheetsToolbar(
                    onConfirm: saveTask,
                    onClose: { dismiss() },
                    title: isEditing ? "Editar Tarefa" : "Nova Tarefa",
                    isConfirmDisabled: !canConfirm
                )
            }
        }
    }

    // MARK: - Task icons

    private var iconSection: some View {
        Section {
            LazyVGrid(
                columns: Array(
                    repeating: GridItem(.flexible(minimum: 0), spacing: 8),
                    count: 4
                ),
                spacing: 12
            ) {
                ForEach(TaskIconChoice.allCases) { choice in
                    iconButton(choice)
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(panel, in: RoundedRectangle(cornerRadius: 30))
            .listRowInsets(EdgeInsets())
            .listRowBackground(Color.clear)
            .listRowSeparator(.hidden)
        } header: {
            sectionTitle("Ícone da Tarefa")
        }
    }

    private func iconButton(_ choice: TaskIconChoice) -> some View {
        let isSelected = TaskIconChoice.matching(editor.iconKey) == choice

        return Button {
            editor.iconKey = choice.rawValue
        } label: {
            VStack(spacing: 5) {
                Image(choice.assetName ?? "")
                    .renderingMode(.template)
                    .resizable()
                    .scaledToFit()
                    .frame(height: 40)
                    .accessibilityHidden(true)

                Text(choice.title)
                    .font(.caption.weight(.bold))
                    .multilineTextAlignment(.center)
            }
            .foregroundStyle(.primary)
            .padding(.vertical, 7)
            .frame(maxWidth: .infinity, minHeight: 76)
            .background(tile, in: RoundedRectangle(cornerRadius: 22))
            .overlay {
                if isSelected {
                    RoundedRectangle(cornerRadius: 22)
                        .strokeBorder(Color.accentColor, lineWidth: 2)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    // MARK: - Scheduling

    private var schedulingSection: some View {
        Section {
            Toggle(
                "Agendar Tarefa",
                isOn: scheduleBinding.animation(expansion)
            )
            .listRowBackground(panel)

            if isScheduled {
                DatePicker(
                    "Data",
                    selection: dateBinding,
                    displayedComponents: [.date, .hourAndMinute]
                )
                .transition(.opacity.combined(with: .move(edge: .top)))
                .listRowBackground(panel)
                .datePickerStyle(.compact)
                .environment(\.locale, Locale(identifier: "pt_BR"))
            }
        } header: {
            sectionTitle("Agendamento")
        }
    }

    // MARK: - Priority

    private var prioritySection: some View {
        Section {
            Toggle("Tarefa prioritária", isOn: $editor.isPriority)
                .listRowBackground(panel)
        } header: {
            sectionTitle("Prioridade")
        }
    }

    // MARK: - Recurrence

    private var recurrenceSection: some View {
        Section {
            Toggle(
                "Repetir Tarefa",
                isOn: $repeatsTask.animation(expansion)
            )
            .listRowBackground(panel)
            .onChange(of: repeatsTask) { _, enabled in
                if !enabled {
                    editor.repeatDays.removeAll()
                }
            }

            if repeatsTask {
                weekdaySelector
                    .listRowInsets(
                        EdgeInsets(top: 4, leading: 8, bottom: 6, trailing: 8)
                    )
                    .listRowBackground(panel)
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }
        } header: {
            sectionTitle("Recorrência")
        }
    }

    private var weekdaySelector: some View {
        HStack(spacing: 4) {
            ForEach(weekdayValues.indices, id: \.self) { index in
                let day = weekdayValues[index]
                let isSelected = editor.repeatDays.contains(day)

                Button {
                    if isSelected {
                        editor.repeatDays.remove(day)
                    } else {
                        editor.repeatDays.insert(day)
                    }
                } label: {
                    Text(weekdays[index])
                        .font(AppFont.subheadline.weight(.semibold))
                        .foregroundStyle(isSelected ? Color.black : Color.primary)
                        .frame(maxWidth: .infinity)
                        .frame(height: 46)
                        .background {
                            Circle()
                                .fill(
                                    isSelected
                                        ? Color.accentColor
                                        : Color(uiColor: .systemGray3)
                                )
                        }
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(weekdayNames[index])
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
    }

    // MARK: - Form labels

    private func sectionTitle(_ title: String) -> some View {
        Text(title)
            .font(AppFont.subheadline.weight(.semibold))
            .foregroundStyle(Color(uiColor: .secondaryLabel))
            .textCase(nil)
            .listRowInsets(
                EdgeInsets(top: 0, leading: 0, bottom: 0, trailing: 0)
            )
    }

    private func errorRow(_ message: String) -> some View {
        Text(message)
            .font(.footnote)
            .foregroundStyle(.red)
            .listRowBackground(Color.clear)
    }

    // MARK: - Delete and save

    private func deleteSection(
        _ onDelete: @escaping () async throws -> Bool
    ) -> some View {
        Section {
            Button("Deletar Tarefa", role: .destructive) {
                confirmDelete = true
            }
            .frame(maxWidth: .infinity)
            .confirmationDialog(
                "Deletar esta tarefa?",
                isPresented: $confirmDelete,
                titleVisibility: .visible
            ) {
                Button("Deletar", role: .destructive) {
                    guard !isDeleting, !editor.isSaving else { return }

                    isDeleting = true
                    deleteError = nil

                    Task {
                        defer { isDeleting = false }

                        do {
                            let deleted = try await onDelete()

                            if !deleted {
                                deleteError = """
                                A exclusão está indisponível. Confira se você criou \
                                esta tarefa e se outra alteração está em andamento.
                                """
                            }
                        } catch is CancellationError {
                            return
                        } catch {
                            deleteError = error.leafMessage
                        }
                    }
                }

                Button("Cancelar", role: .cancel) {}
            }
        }
    }

    private func saveTask() {
        guard canConfirm else { return }

        Task {
            if await editor.save() {
                onSaved()
                dismiss()
            }
        }
    }
}

/// The toolbar used when creating or editing a task.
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
            .disabled(isConfirmDisabled)
        }
    }
}

#Preview {
    SheetAddTask()
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
}
