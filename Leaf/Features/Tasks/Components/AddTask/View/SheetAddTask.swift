//
//  SheetAddTask.swift
//  Leaf
//
//  Created by Mirella Bransford Lourenço on 07/12/26.
//

import SwiftUI
import CloudKit

private enum ScheduleMode: Hashable {
    /// When the task happens.
    case unscheduled
    /// The task has no date.
    case once
    /// The task happens on one day.
    case weekly
/// The task repeats on days of the week.
}

/// A sheet that creates a task or edits an existing one.
///
/// The user enters a title that follows ``TaskTitleValidator``, chooses an icon,
/// and can schedule the task or select the days on which it repeats.
/// When editing, the user can also delete the task.
struct SheetAddTask: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var editor: TaskEditorViewModel
    @State private var scheduleMode: ScheduleMode
    @State private var selectedDate: Date
    @State private var confirmDelete = false
    @State private var isDeleting = false
    @State private var deleteError: String?

    private let isEditing: Bool
    private let onSaved: () -> Void
    private let onCreated: (CKRecord) -> Void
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

    /// Creates the sheet.
    ///
    /// - Parameters:
    ///   - repository: The repository that saves the task.
    ///   - task: The task to edit. Pass `nil` to create one.
    ///   - onDelete: Deletes the task. Pass `nil` to hide the delete button.
    ///   - onSaved: Called after the task was saved.
    init(
        repository: any TaskRepositoryProtocol = CloudKitTaskRepository(),
        task: CKRecord? = nil,
        onDelete: (() async throws -> Bool)? = nil,
        onCreated: @escaping (CKRecord) -> Void = { _ in },
        onSaved: @escaping () -> Void = {}
    ) {
        let model = TaskEditorViewModel(repository: repository, task: task)

        _editor = State(initialValue: model)
        _selectedDate = State(initialValue: model.scheduledDate ?? .now)

        let initialMode: ScheduleMode
        if !model.repeatDays.isEmpty {
            initialMode = .weekly
        } else if model.scheduledDate != nil {
            initialMode = .once
        } else {
            initialMode = .unscheduled
        }

        _scheduleMode = State(initialValue: initialMode)

        self.isEditing = task != nil
        self.onDelete = onDelete
        self.onSaved = onSaved
        self.onCreated = onCreated
    }

    /// Whether the title breaks a rule of ``TaskTitleValidator``.
    private var isTitleInvalid: Bool {
        editor.titleIssue != nil
    }

    /// The message shown under the title, once the user has typed something.
    private var titleMessage: String? {
        guard !editor.title.isEmpty else { return nil }
        return editor.titleIssue?.message
    }

    private var canConfirm: Bool {
        !isTitleInvalid
            && editor.canSave
            && !isDeleting
            && (scheduleMode != .weekly || !editor.repeatDays.isEmpty)
    }

    /// The form, the toolbar and the alerts.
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
                    .onChange(of: editor.title) { _, newValue in
                        let clean = TaskTitleValidator.sanitize(newValue)
                        if clean != newValue {
                            editor.title = clean
                        }
                    }
                } footer: {
                    titleFooter
                }

                iconSection
                schedulingSection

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
                    isConfirmDisabled: !canConfirm,
                    isSaving: editor.isSaving
                )
            }
            .interactiveDismissDisabled(editor.isSaving)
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
            Picker("Agendamento", selection: $scheduleMode.animation(expansion)) {
                Text("Sem agendamento").tag(ScheduleMode.unscheduled)
                Text("Uma vez").tag(ScheduleMode.once)
                Text("Toda semana").tag(ScheduleMode.weekly)
            }
            .pickerStyle(.menu)
            .listRowBackground(panel)

            switch scheduleMode {
            case .unscheduled:
                EmptyView()

            case .once:
                DatePicker(
                    "Data",
                    selection: $selectedDate,
                    displayedComponents: [.date, .hourAndMinute]
                )
                .datePickerStyle(.compact)
                .environment(\.locale, Locale(identifier: "pt_BR"))
                .listRowBackground(panel)
                .transition(.opacity.combined(with: .move(edge: .top)))

            case .weekly:
                weekdaySelector
                    .listRowInsets(
                        EdgeInsets(top: 4, leading: 8, bottom: 6, trailing: 8)
                    )
                    .listRowBackground(panel)
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }
        } footer: {
            if scheduleMode == .weekly && editor.repeatDays.isEmpty {
                Text("Escolha pelo menos um dia da semana.")
            }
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

    /// The rule that the title breaks, or the character count while it's valid.
    private var titleFooter: some View {
        HStack(alignment: .firstTextBaseline) {
            if let titleMessage {
                Text(titleMessage)
                    .foregroundStyle(.red)
            }

            Spacer(minLength: 8)

            Text("\(editor.title.count)/\(TaskTitleValidator.maxLength)")
                .foregroundStyle(.secondary)
                .monospacedDigit()
        }
        .font(.footnote)
        .accessibilityElement(children: .combine)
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

        switch scheduleMode {
        case .unscheduled:
            editor.scheduledDate = nil
            editor.repeatDays.removeAll()

        case .once:
            editor.scheduledDate = selectedDate
            editor.repeatDays.removeAll()

        case .weekly:
            editor.scheduledDate = nil
        }

        Task {
            guard await editor.save() else { return }

            if let createdTask = editor.createdTask {
                onCreated(createdTask)
            }

            onSaved()
            dismiss()
        }
    }
}

/// The toolbar used when creating or editing a task.
struct SheetsToolbar: ToolbarContent {
    /// Called when the user confirms.
    let onConfirm: () -> Void
    /// Called when the user closes the sheet.
    let onClose: () -> Void
    /// The title of the toolbar.
    let title: String
<<<<<<< HEAD
    /// Whether the confirm button is disabled.
    var isConfirmDisabled: Bool = false
=======
    var isConfirmDisabled = false
    var isSaving = false
>>>>>>> dev

    /// The close and confirm buttons.
    var body: some ToolbarContent {
        ToolbarItem(placement: .cancellationAction) {
            Button(role: .close, action: onClose)
                .disabled(isSaving)
        }

        ToolbarItem(placement: .principal) {
            Text(title)
                .font(.headline)
        }

        ToolbarItem(placement: .confirmationAction) {
            if isSaving {
                ProgressView()
                    .controlSize(.small)
                    .frame(width: 44, height: 44)
                    .accessibilityLabel("Salvando tarefa")
            } else {
                Button(role: .confirm) {
                    onConfirm()
                }
                .buttonStyle(.glassProminent)
                .tint(Color("AccentColor"))
                .disabled(isConfirmDisabled)
                .accessibilityLabel("Salvar tarefa")
            }
        }
    }
}

#Preview {
    SheetAddTask()
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
}
