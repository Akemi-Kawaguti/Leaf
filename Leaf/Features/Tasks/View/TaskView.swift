import CloudKit
import Combine
import SwiftUI

/// The "Tarefas" tab, where the user lists, creates, edits and completes tasks.
///
/// The content is provided by ``HouseholdTasksScreen`` in the ``HouseholdTasksMode/tasks`` mode.
struct TaskView: View {
    /// The task list.
    var body: some View {
        HouseholdTasksScreen(mode: .tasks)
    }
}

/// How ``HouseholdTasksScreen`` presents the household tasks.
enum HouseholdTasksMode {
    /// Pending tasks of a day chosen in a week picker, shown as a list of cards.
    case home
    /// Pending or completed tasks of today, shown as a grid, with a filter by resident
    /// and a button to add tasks.
    case tasks
}

/// Loads the household and shows its tasks.
///
/// While the household is loading, the screen shows a progress indicator. If
/// the household cannot be loaded or is not set up yet, it shows the reason and
/// a button to try again. It also retries when
/// ``Foundation/Notification/Name/householdDatabaseDidChange`` is posted.
struct HouseholdTasksScreen: View {
    
    /// The household of the signed-in account, if setup is complete.
    @Environment(\.leafHousehold) private var leafHousehold
    
    /// How the tasks are presented.
    let mode: HouseholdTasksMode

    /// Creates the screen in the given mode.
    init(mode: HouseholdTasksMode) {
        self.mode = mode
    }

    private let repository = CloudKitTaskRepository()
    private let householdRepository = CloudKitHouseholdRepository()

    @State private var session: TaskListSession?
    @State private var setupError: String?
    @State private var setupID = UUID()

    /// The content that matches the household loading state.
    var body: some View {
        ZStack {
            Color.appBg
                .ignoresSafeArea()

            Group {
                if let session {
                    TaskListContent(session: session,repository: CloudKitTaskRepository(readContext: session.context),mode: mode)
                } else if let setupError {
                    ContentUnavailableView {
                        Label("Tarefas indisponíveis", systemImage: "exclamationmark.circle")
                    } description: {
                        Text(setupError)
                    } actions: {
                        Button("Tentar novamente") {
                            setupID = UUID()
                        }
                    }
                } else {
                    ProgressView("Carregando residência…")
                }
            }
            .task(id: setupID) {
                await loadSession()
            }
            .onReceive(
                NotificationCenter.default.publisher(for: .householdDatabaseDidChange)
            ) { _ in
                if session == nil {
                    setupID = UUID()
                }
            }
        }
    }

    /// Resolves the household context, the household time zone and the current account.
    @MainActor
    private func loadSession() async {
        setupError = nil

        do {
            if let result = leafHousehold {
                session = TaskListSession(
                    context: result.context,
                    householdID: result.household.id,
                    accountID: try await CKContainer.default().userRecordID(),
                    timeZone: try result.household.timeZone
                )
                return
            }
            
            let context = try await repository.householdContext()

            guard let household = try await householdRepository.fetchHousehold(
                in: context
            ) else {
                try Task.checkCancellation()
                setupError = "Conclua a configuração da residência para ver as tarefas."
                return
            }

            let accountID = try await CKContainer.default().userRecordID()
            let timeZone = try household.timeZone
            try Task.checkCancellation()

            session = TaskListSession(
                context: context,
                householdID: household.id,
                accountID: accountID,
                timeZone: timeZone
            )
        } catch {
            guard !Task.isCancelled else { return }
            setupError = error.leafMessage
        }
    }
}

/// What the task list needs once the household is known.
private struct TaskListSession {
    /// The database and zone of the household.
    let context: HouseholdContext
    /// The record ID of the household.
    let householdID: CKRecord.ID
    /// The signed-in account.
    let accountID: CKRecord.ID
    /// The household time zone.
    let timeZone: TimeZone
}

/// The task list of a loaded household.
private struct TaskListContent: View {
    /// The loaded household session.
    let session: TaskListSession
    /// The repository that reads and changes tasks.
    let repository: any TaskRepositoryProtocol
    /// Whether the list is the Home or the Tasks tab.
    let mode: HouseholdTasksMode

    @State private var model: TaskViewModel
    @State private var residents: [ResidentProfile] = []
    @State private var residentsError: String?
    @State private var selectedSection: SegmentedControl.TaskSection = .toDo
    @State private var selectedCard: TaskCardData?
    @State private var showAddTask = false
    @State private var showEditTask = false
    @State private var refreshID = UUID()
    @State private var homeDay = Date.now

    private let residentRepository = CloudKitResidentRepository()

    /// Creates the list for a session.
    init(session: TaskListSession, repository: any TaskRepositoryProtocol, mode: HouseholdTasksMode) {
        self.session = session
        self.repository = repository
        self.mode = mode

        _model = State(initialValue: TaskViewModel(
            repository: repository,
            currentAccountID: session.accountID,
            timeZone: session.timeZone,
            showsAllTasks: mode == .tasks,
            pendingOnly: mode == .home
        ))
    }

    /// The task records to show for the current mode and section.
    private var records: [CKRecord] {
        if mode == .home {
            var calendar = Calendar(identifier: .gregorian)
            calendar.timeZone = session.timeZone

            guard calendar.isDate(homeDay, inSameDayAs: model.selectedDay) else {
                return []
            }

            return model.pendingTasks
        }

        switch selectedSection {
        case .toDo:
            return model.visiblePendingTasks
        case .completed:
            return model.visibleCompletedTasks
        }
    }

    /// "Tarefas de hoje" for today, and "Tarefas do dia" for any other day.
    private var homeSectionTitle: String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = session.timeZone

        return calendar.isDateInToday(homeDay)
            ? "Tarefas de hoje"
            : "Tarefas do dia"
    }

    private var emptyTitle: String {
        if mode == .home {
            return "Nenhuma tarefa prevista"
        }

        if let selectedResident = model.selectedResident {
            let isCurrentResident = selectedResident.accountRecordName == session.accountID.recordName
            let targetName = isCurrentResident ? "você" : selectedResident.name
            return selectedSection == .toDo
                ? "Nenhuma tarefa a fazer para \(targetName)"
                : "Nenhuma tarefa concluída por \(targetName)"
        }

        return selectedSection == .toDo
            ? "Nenhuma tarefa a fazer"
            : "Nenhuma tarefa concluída"
    }

    private var emptyMessage: String {
        if mode == .home {
            return "Não há tarefas pendentes neste dia para ver por aqui."
        }

        if model.selectedResident != nil {
            return "Toque novamente no avatar para limpar o filtro ou mude de aba."
        }

        return selectedSection == .toDo
            ? "Adicione uma nova tarefa primeiro para organizar a casa."
            : "As tarefas concluídas aparecerão aqui assim que forem finalizadas."
    }

    /// Restarts the task load when the selected day or the refresh revision changes.
    private struct TaskLoadID: Hashable {
        /// The day being shown, or `nil` outside the Home tab.
        let day: Date?
        /// Changes to force a reload.
        let revision: UUID
    }

    private var taskLoadID: TaskLoadID {
        TaskLoadID(
            day: mode == .home ? homeDay : nil,
            revision: refreshID
        )
    }

    /// The task list, the filters and the sheets.
    var body: some View {
        NavigationStack {
            ZStack {
                Color.appBg
                    .ignoresSafeArea()

                VStack(spacing: 16) {
                    if mode == .home {
                        VStack(alignment: .leading, spacing: 16) {
                            HomeWeekPicker(
                                selectedDay: homeDay,
                                timeZone: session.timeZone,
                                onSelect: { homeDay = $0 }
                            )

                            Text(homeSectionTitle)
                                .font(.title2.bold())
                        }
                        .padding(.horizontal)
                    } else {
                        if !residents.isEmpty {
                            residentFilter
                                .padding(.top)
                        }

                        SegmentedControl(selection: $selectedSection)
                            .padding(.horizontal)
                    }

                    if let error = model.loadError {
                        Text("Falha ao atualizar as tarefas: \(error.leafMessage)")
                            .foregroundStyle(.secondary)

                        Button("Tentar novamente") {
                            model.invalidateDayCache()
                            refreshID = UUID()
                        }
                    }

                    if model.failureCount > 0 {
                        Text("Alguns registros não foram carregados.")
                            .foregroundStyle(.secondary)
                    }

                    if let residentsError {
                        Text("Falha ao carregar os moradores: \(residentsError)")
                            .foregroundStyle(.secondary)
                    }

                    if model.isLoading {
                        ProgressView()
                            .controlSize(.small)
                            .frame(maxWidth: .infinity)
                            .accessibilityLabel("Atualizando tarefas")
                    } else if records.isEmpty && model.loadError == nil
                                && model.failureCount == 0 {
                        VStack(spacing: 10) {
                            Image(systemName: "app.slash")
                                .font(.system(size: 48, weight: .semibold))
                                .foregroundStyle(.secondary)
                                .accessibilityHidden(true)

                            Text(emptyTitle)
                                .font(.custom("Grandstander-Bold", size: 20))
                                .foregroundStyle(.primary)
                                .multilineTextAlignment(.center)

                            Text(emptyMessage)
                                .font(.system(size: 15))
                                .foregroundStyle(.secondary)
                                .multilineTextAlignment(.center)
                                .frame(maxWidth: 270)

                            if mode == .tasks && selectedSection == .toDo {
                                Button("Adicionar tarefa") {
                                    showAddTask = true
                                }
                                .buttonStyle(.borderedProminent)
                                .padding(.top, 6)
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 24)
                        .padding(.horizontal, 24)
                    }

                    ScrollView(showsIndicators: false) {
                        if mode == .home {
                            LazyVStack(spacing: 12) {
                                ForEach(records.map(makeCard)) { card in
                                    Button {
                                        selectedCard = card
                                    } label: {
                                        HomeTaskCard(task: card)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(.horizontal)
                            .padding(.vertical, 8)
                        } else {
                            TaskGrid(
                                tasks: records.map(makeCard),
                                onTaskTap: { selectedCard = $0 }
                            )
                            .padding(.horizontal, 8)
                            .padding(.vertical, 8)
                        }
                    }
                }
                .navigationTitle(mode == .home ? "Leaf" : "Tarefas")
                .toolbarTitleDisplayMode(.inlineLarge)
                .toolbar {
                    if mode == .tasks {
                        AppToolbar(
                            onNotificacoes: {},
                            onAdicionar: { showAddTask = true }
                        )
                    }
                }
                .sheet(isPresented: $showAddTask) {
                    SheetAddTask(
                        repository: repository,
                        onCreated: { record in
                            selectedSection = .toDo

                            if let selected = model.selectedResident,
                               selected.accountRecordName != session.accountID.recordName {
                                model.selectedResident = nil
                            }

                            model.didCreateTask(record)
                            refreshID = UUID()
                        }
                    )
                    .environment(\.timeZone, session.timeZone)
                    .presentationDetents([.large])
                    .presentationDragIndicator(.visible)
                }
                .sheet(item: $selectedCard, onDismiss: { showEditTask = false }) { card in
                    if let task = (model.pendingTasks + model.completedTasks)
                        .first(where: { $0.recordID == card.id }) {
                        detail(for: task)
                    } else {
                        ContentUnavailableView(
                            "Tarefa indisponível",
                            systemImage: "checklist",
                            description: Text("A lista da residência foi atualizada.")
                        )
                    }
                }
            }
        }
        .onReceive(
            NotificationCenter.default.publisher(for: .householdDatabaseDidChange)
        ) { _ in
            model.invalidateDayCache()
            refreshID = UUID()
        }
        .task(id: taskLoadID) {
            let day = mode == .home ? homeDay : Date.now
            await model.selectDay(day)
        }
        .task(id: refreshID) {
            await loadResidents()
        }
    }

    /// Filters tasks by resident. Tapping the selected resident clears the filter.
    private var residentFilter: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 12) {
                ForEach(residents) { resident in
                    let isSelected = model.selectedResident?.id == resident.id
                    let isCurrentResident = resident.accountRecordName == session.accountID.recordName
                    let displayName = isCurrentResident ? "Você" : resident.name

                    Button {
                        model.selectedResident = isSelected ? nil : resident
                    } label: {
                        VStack(spacing: 6) {
                            Image(resident.face.assetName)
                                .resizable()
                                .scaledToFit()
                                .frame(width: 52, height: 52)
                                .padding(4)
                                .overlay {
                                    if isSelected {
                                        Circle()
                                            .strokeBorder(Color.accentColor, lineWidth: 2)
                                    }
                                }
                                .accessibilityHidden(true)

                            Text(displayName)
                                .font(.caption.weight(isSelected ? .bold : .medium))
                                .foregroundStyle(isSelected ? Color.accentColor : Color.primary)
                                .lineLimit(1)
                                .truncationMode(.tail)
                        }
                        .frame(width: 64)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 16)
        }
    }

    /// The detail sheet of a task, which can open the edit sheet.
    private func detail(for task: CKRecord) -> some View {
        let card = makeCard(task)
        let canManage = model.canManage(task)

        return SheetTaskDetail(
            task: card,
            canManage: canManage,
            isBusy: model.busyTaskIDs.contains(task.recordID),
            errorMessage: model.mutationError?.leafMessage,
            onEdit: { showEditTask = true },
            onComplete: {
                Task {
                    _ = await model.complete(task) {
                        selectedCard = nil

                        if mode == .tasks {
                            selectedSection = .completed
                        }
                    }
                }
            }
        )
        .sheet(isPresented: $showEditTask) {
            SheetEditTask(
                repository: repository,
                task: task,
                onSaved: {
                    showEditTask = false
                    selectedCard = nil
                    model.invalidateDayCache()
                    refreshID = UUID()
                },
                onDelete: {
                    let deleted = try await model.deleteIfAllowed(task)

                    if deleted {
                        showEditTask = false
                        selectedCard = nil
                    }

                    return deleted
                }
            )
            .environment(\.timeZone, session.timeZone)
            .presentationDetents([.large])
            .presentationDragIndicator(.visible)
        }
        .presentationDetents([.medium])
        .presentationDragIndicator(.visible)
    }

    /// Converts a task record into the values shown on a card.
    ///
    /// The card uses the name, avatar and color of the resident who created the task.
    private func makeCard(_ record: CKRecord) -> TaskCardData {
        let author = HouseholdTaskIdentity.authorAccountName(
            of: record,
            currentAccountID: session.accountID
        )
        let resident = residents.first { $0.accountRecordName == author }

        let dateStyle = Date.FormatStyle()
            .day()
            .month(.abbreviated)
            .year()
            .locale(Locale(identifier: "pt_BR"))

        var householdDateStyle = dateStyle
        householdDateStyle.timeZone = session.timeZone
        
        let dateLabel: String

        if mode == .home {
            dateLabel = model.selectedDay.formatted(householdDateStyle)
        } else if let scheduledDate = record["scheduledDate"] as? Date {
            dateLabel = scheduledDate.formatted(householdDateStyle)
        } else {
            let repeatDays = record["repeatDays"] as? [String] ?? []
            dateLabel = repeatDays.isEmpty ? "Sem agendamento" : "Semanal"
        }

        return TaskCardData(
                    id: record.recordID,
                    title: record["title"] as? String ?? "Tarefa",
                    date: dateLabel,
                    icon: record["iconKey"] as? String ?? TaskIconChoice.general.rawValue,
                    memberName: resident?.name ?? "Morador",
                    memberAvatar: resident?.avatar ?? "Avatar1",
                    memberColor: resident?.color ?? "postItBlue",
                    isCompleted: model.completedTasks.contains {
                        $0.recordID == record.recordID
                    }
        )
    }

    /// Loads the residents of the household, sorted by name.
    @MainActor
    private func loadResidents() async {
        do {
            let result = try await residentRepository.fetchAllResidents(
                householdID: session.householdID,
                in: session.context
            )
            try Task.checkCancellation()

            residents = result.sorted {
                $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending
            }

            if let selected = model.selectedResident {
                model.selectedResident = residents.first { $0.id == selected.id }
            }

            residentsError = nil
        } catch {
            guard !Task.isCancelled else { return }
            residentsError = error.leafMessage
        }
    }
}

#Preview {
    TaskView()
}

#Preview("Empty State - Tasks") {
    ZStack {
        Color.appBg
            .ignoresSafeArea()

        VStack(spacing: 10) {
            Image(systemName: "app.slash")
                .font(.system(size: 48, weight: .semibold))
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)

            Text("Nenhuma tarefa a fazer")
                .font(.custom("Grandstander-Bold", size: 20))
                .foregroundStyle(.primary)
                .multilineTextAlignment(.center)

            Text("Adicione uma nova tarefa primeiro para organizar a casa.")
                .font(.system(size: 15))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 270)

            Button("Adicionar tarefa") {}
                .buttonStyle(.borderedProminent)
                .padding(.top, 6)
        }
        .padding(.vertical, 24)
        .padding(.horizontal, 24)
    }
}
