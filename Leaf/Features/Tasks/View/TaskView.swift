import CloudKit
import Combine
import SwiftUI

struct TaskView: View {
    private let repository = CloudKitTaskRepository()
    private let householdRepository = CloudKitHouseholdRepository()

    @State private var session: TaskListSession?
    @State private var setupError: String?
    @State private var setupID = UUID()

    var body: some View {
        Group {
            if let session {
                TaskListContent(session: session, repository: repository)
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

    @MainActor
    private func loadSession() async {
        setupError = nil

        do {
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
            setupError = error.localizedDescription
        }
    }
}

private struct TaskListSession {
    let context: HouseholdContext
    let householdID: CKRecord.ID
    let accountID: CKRecord.ID
    let timeZone: TimeZone
}

private struct TaskListContent: View {
    let session: TaskListSession
    let repository: any TaskRepositoryProtocol

    @State private var model: TaskViewModel
    @State private var residents: [ResidentProfile] = []
    @State private var residentsError: String?
    @State private var selectedSection: SegmentedControl.TaskSection = .toDo
    @State private var selectedCard: TaskCardData?
    @State private var showAddTask = false
    @State private var showEditTask = false
    @State private var refreshID = UUID()

    private let residentRepository = CloudKitResidentRepository()

    init(session: TaskListSession, repository: any TaskRepositoryProtocol) {
        self.session = session
        self.repository = repository
        _model = State(initialValue: TaskViewModel(
            repository: repository,
            currentAccountID: session.accountID,
            timeZone: session.timeZone
        ))
    }

    private var records: [CKRecord] {
        switch selectedSection {
        case .toDo:
            return model.visiblePendingTasks
        case .completed:
            return model.visibleCompletedTasks
        }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                if !residents.isEmpty {
                    residentFilter
                }

                SegmentedControl(selection: $selectedSection)
                    .padding(.horizontal, 16)

                if let error = model.loadError {
                    Text("Falha ao atualizar as tarefas: \(error.localizedDescription)")
                        .foregroundStyle(.secondary)

                    Button("Tentar novamente") {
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

                if model.isLoading && records.isEmpty {
                    ProgressView()
                } else if records.isEmpty && model.loadError == nil
                            && model.failureCount == 0 {
                    Text(selectedSection == .toDo
                         ? "Nenhuma tarefa a fazer neste dia."
                         : "Nenhuma tarefa concluída neste dia.")
                        .foregroundStyle(.secondary)
                }

                ScrollView(showsIndicators: false) {
                    TaskGrid(
                        tasks: records.map(makeCard),
                        onTaskTap: { selectedCard = $0 }
                    )
                    .padding(.horizontal, 8)
                    .padding(.vertical, 8)
                }
            }
            .navigationTitle("Tarefas")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                AppToolbar(
                    onNotificacoes: {},
                    onAdicionar: { showAddTask = true }
                )
            }
            .sheet(isPresented: $showAddTask) {
                SheetAddTask(repository: repository) {
                    showAddTask = false
                    refreshID = UUID()
                }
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
        .onReceive(
            NotificationCenter.default.publisher(for: .householdDatabaseDidChange)
        ) { _ in
            refreshID = UUID()
        }
        .task(id: refreshID) {
            await model.selectDay(.now)
            guard !Task.isCancelled else { return }
            await loadResidents()
        }
    }

    private var residentFilter: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack {
                Button("Todos") {
                    model.selectedResident = nil
                }
                .buttonStyle(.bordered)
                .tint(model.selectedResident == nil ? .accentColor : .secondary)

                ForEach(residents) { resident in
                    Button(resident.name) {
                        model.selectedResident = resident
                    }
                    .buttonStyle(.bordered)
                    .tint(model.selectedResident?.id == resident.id
                          ? .accentColor : .secondary)
                }
            }
            .padding(.horizontal, 16)
        }
    }

    private func detail(for task: CKRecord) -> some View {
        let card = makeCard(task)
        let canManage = model.canManage(task)

        return SheetTaskDetail(
            task: card,
            canManage: canManage,
            isBusy: model.busyTaskIDs.contains(task.recordID),
            errorMessage: model.mutationError?.localizedDescription,
            onEdit: { showEditTask = true },
            onComplete: {
                Task {
                    if await model.complete(task) {
                        selectedCard = nil
                        selectedSection = .completed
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
                    refreshID = UUID()
                },
                onDelete: {
                    let deleted = await model.delete(task)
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

        return TaskCardData(
            id: record.recordID,
            title: record["title"] as? String ?? "Tarefa",
            date: model.selectedDay.formatted(householdDateStyle),
            icon: record["iconKey"] as? String ?? "Dish",
            memberName: resident?.name ?? "Morador",
            memberAvatar: resident?.avatar ?? "Avatar1",
            memberColor: resident?.color ?? "postItBlue",
            isPriority: (record["priority"] as? NSNumber)?.boolValue ?? false,
            isCompleted: model.completedTasks.contains {
                $0.recordID == record.recordID
            }
        )
    }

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
            residentsError = error.localizedDescription
        }
    }
}

#Preview {
    TaskView()
}
