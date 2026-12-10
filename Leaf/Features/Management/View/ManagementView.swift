//
//  ManagementView.swift
//  Leaf
//
//  Created by João Cláudio dos Santos Souza on 03/12/26.
//

import SwiftUI
import CloudKit

/// "Gestão" tab. Loads the household session, then shows members and reports.
struct ManagementView: View {
    
    /// The household of the signed-in account, if setup is complete.
    @Environment(\.leafHousehold) private var leafHousehold
    
    /// Whether the management tab is the visible one. The data loads only then.
    let isSelected: Bool

    /// Where loading the household session stands.
    @State private var state: ManagementSessionState = .loading

    /// The content that matches the state of the session.
    var body: some View {
        NavigationStack {
            content
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color("appBg"))
                .navigationTitle("Gestão")
                .toolbarTitleDisplayMode(.inlineLarge)
        }
        .task(id: isSelected) {
            guard isSelected else { return }
            await loadSession()
        }
    }

    @ViewBuilder
    private var content: some View {
        switch state {
        case .loading:
            ProgressView()
                .accessibilityLabel("Carregando gestão")
                .padding(.top, 24)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)

        case .ready(let session):
            ManagementContentView(session: session, isSelected: isSelected)

        case .incomplete:
            message(
                "Sua residência ainda não está pronta.",
                detail: "Conclua a configuração do perfil e da residência para ver a gestão."
            )

        case .failed(let error):
            message(
                "Não foi possível carregar a gestão.",
                detail: error.leafMessage
            )
        }
    }

    /// A message with a button that retries loading the session.
    private func message(_ title: String, detail: String) -> some View {
        ContentUnavailableView {
            Label(title, systemImage: "house")
        } description: {
            Text(detail)
        } actions: {
            Button("Tentar novamente") {
                Task { await loadSession() }
            }
        }
    }

    /// Loads the household session, unless one is already shown.
    private func loadSession() async {
        // Keep a ready session on screen while it is refreshed in the background.
        if case .ready = state { return }

        state = .loading

        do {
            if let result = leafHousehold {
                state = .ready(
                    ManagementSession(
                        context: result.context,
                        household: result.household,
                        currentResident: result.resident,
                        currentAccountID: try await CKContainer.default().userRecordID(),
                        timeZone: try result.household.timeZone
                    )
                )
            } else {
                state = try await ManagementSession.load()
            }
        } catch {
            guard !Task.isCancelled else { return }
            state = .failed(error)
        }
    }
}

/// The management screen once the household session exists.
private struct ManagementContentView: View {

    /// The loaded household session.
    let session: ManagementSession
    /// Whether the management tab is the visible one. The data reloads only then.
    let isSelected: Bool

    /// The household members and the removal mode.
    @State private var members: MembersViewModel
    /// The weekly report of the household.
    @State private var report: ManagementReportViewModel
    /// The data of the weekly bar chart.
    @State private var chart: WeeklyChartViewModel
    /// The invitation of new members.
    @State private var invitation: AddMembersViewModel
    @State private var showsRemovalError = false
    @State private var showsEditProfile = false
    @State private var refreshID = UUID()

    /// Creates the screen for a loaded session.
    init(session: ManagementSession, isSelected: Bool) {
        let taskRepository = CloudKitTaskRepository(readContext: session.context)

        self.session = session
        self.isSelected = isSelected
        _members = State(initialValue: MembersViewModel(session: session))
        _report = State(
            initialValue: ManagementReportViewModel(
                repository: taskRepository,
                currentAccountID: session.currentAccountID,
                timeZone: session.timeZone
            )
        )
        _chart = State(initialValue: WeeklyChartViewModel(timeZone: session.timeZone))
        _invitation = State(
            initialValue: AddMembersViewModel(
                repository: taskRepository,
                context: session.context,
                household: session.household,
                currentResident: session.currentResident
            )
        )
    }

    /// The members, the reports and the sheets and alerts of the screen.
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                MembersSectionView(
                    viewModel: members,
                    onAddMembers: {
                        Task { await invitation.prepareInvitation() }
                    },
                    onEditProfile: {
                        showsEditProfile = true
                    }
                )
                .sheet(isPresented: $showsEditProfile) {
                    EditProfileView(members: members)
                }

                reportsSection
            }
            .padding()
        }
        .scrollIndicators(.hidden)
        .refreshable {
            await reloadAll()
        }
        .task(id: isSelected ? refreshID : nil) {
            guard isSelected else { return }
            await reloadAll()
        }
        .onReceive(
            NotificationCenter.default.publisher(for: .householdDatabaseDidChange)
        ) { _ in
            guard isSelected else { return }
            refreshID = UUID()
        }
        .onChange(of: members.members) { _, newMembers in
            report.updateResidents(newMembers)
        }
        .onChange(of: members.removalError == nil) { _, noError in
            showsRemovalError = !noError
        }
        .sheet(isPresented: shareBinding) {
            if let share = invitation.shareToPresent {
                HouseholdSharingView(share: share)
            }
        }
        .alert(
            memberAlertTitle,
            isPresented: confirmationBinding,
            presenting: members.memberPendingRemoval
        ) { member in
            Button("Cancelar", role: .cancel) {
                members.cancelRemoval()
            }
            Button("Remover", role: .destructive) {
                Task { await members.confirmRemoval(member) }
            }
        } message: { _ in
            Text("Ele perderá o acesso à residência. As tarefas dele continuam registradas.")
        }
        .alert(
            "Não foi possível remover o membro.",
            isPresented: $showsRemovalError
        ) {
            Button("OK") {
                members.clearRemovalError()
            }
        } message: {
            if let error = members.removalError {
                Text(error.leafMessage)
            }
        }
        .alert(
            "Não foi possível abrir o convite.",
            isPresented: invitationErrorBinding
        ) {
            Button("OK", role: .cancel) {}
        } message: {
            if let error = invitation.invitationError {
                Text(error.leafMessage)
            }
        }
    }

    // MARK: - Reports

    /// The weekly chart and the progress of each member.
    private var reportsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Relatórios")
                    .font(AppFont.title2Emphasized)

                Text("Acompanhe o andamento das tarefas na residência.")
                    .font(AppFont.subheadline)
                    .foregroundStyle(.secondary)
            }

            if let error = report.loadError {
                Text("Não foi possível atualizar o relatório: \(error.leafMessage)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            if report.report != nil {
                WeeklyTasksCard(
                    chart: chart,
                    color: Color(members.currentResident.color)
                )

                MemberProgressCard(
                    progress: report.residentProgress,
                    currentResidentID: session.currentResident.id
                )
            } else if report.loadError == nil {
                ProgressView()
                    .accessibilityLabel("Carregando relatório")
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
            }
        }
    }


    @MainActor
    private func reloadAll() async {
        async let membersLoad: Void = members.load()
        async let reportLoad: Void = report.loadWeek(containing: .now)

        _ = await (membersLoad, reportLoad)

        guard !Task.isCancelled else { return }

        report.updateResidents(members.members)

        if report.loadError == nil {
            chart.update(with: report.dailyProgress)
        }
    }


    private var memberAlertTitle: String {
        guard let member = members.memberPendingRemoval else { return "Remover membro?" }
        return "Remover \(member.name)?"
    }

    private var confirmationBinding: Binding<Bool> {
        Binding(
            get: { members.memberPendingRemoval != nil },
            set: { isPresented in
                if !isPresented { members.cancelRemoval() }
            }
        )
    }

    private var shareBinding: Binding<Bool> {
        Binding(
            get: { invitation.shareToPresent != nil },
            set: { isPresented in
                if !isPresented { invitation.dismissInvitation() }
            }
        )
    }

    private var invitationErrorBinding: Binding<Bool> {
        Binding(
            get: { invitation.invitationError != nil },
            set: { isPresented in
                if !isPresented {
                    invitation.clearInvitationError()
                }
            }
        )
    }
}
