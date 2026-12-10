import CloudKit
import Combine
import SwiftUI

private enum OnboardingRoute: Hashable {
    /// The introduction of the tasks, the first step.
    case tasksIntro
    /// The introduction of the results.
    case resultsIntro
    /// The profile screen of the person who creates the household.
    case ownerProfile
    /// The profile screen of a person who joined by invitation.
    case participantProfile
    /// The screen to add members.
    case addMembers
}

private enum OnboardingEntry {
    /// Checking whether the account already has a household.
    case loading
    /// The user starts the household: the welcome screen comes first.
    case host
    /// The user was invited. Shows who invited them (name and avatar) and asks for a profile.
    case guest(name: String, face: Face)
    /// The invitation was accepted, but the household or the inviter's profile is not ready yet.
    case waiting
    /// Checking failed. Carries the message to show.
    case failed(String)
}

/// The onboarding flow: introduction, profile and members.
///
/// Checks the account first, because someone who joined by invitation skips the household creation.
struct OnboardingFlowView: View {
    /// Called when onboarding finishes, with the tab to open and the household.
    let onFinish: (MainTab, HouseholdSetupResult) -> Void
    
    @State private var entry: OnboardingEntry = .loading
    @State private var path: [OnboardingRoute] = []
    @State private var setupResult: HouseholdSetupResult?
    @State private var isSubmitting = false
    @State private var submissionError: String?
    @State private var refreshID = UUID()
    
    private let tasks = CloudKitTaskRepository()
    private let households = CloudKitHouseholdRepository()
    private let residents = CloudKitResidentRepository()
    private let resolver = CloudKitHouseholdContextResolver()
    private let draftStore = UserDefaultsOnboardingDraftStore()
    private let coordinator = HouseholdSetupCoordinator.shared
    
    /// The screen that matches where the user is in onboarding.
    var body: some View {
        NavigationStack(path: $path) {
            ZStack {
                Color.appBg
                    .ignoresSafeArea()
                
                entryView
                    .navigationDestination(for: OnboardingRoute.self) { route in
                        switch route {
                        case .tasksIntro:
                            OnboardingAnimation {
                                path.append(.resultsIntro)
                            }
                            
                        case .resultsIntro:
                            ResultsOnboardingIntro(onResults: {
                                path.append(.ownerProfile)
                            })
                        case .ownerProfile:
                            profile(for: .owner)
                            
                        case .participantProfile:
                            profile(for: .participant)
                            
                        case .addMembers:
                            if let result = setupResult {
                                AddMembersView(
                                    repository: tasks,
                                    creatorName: result.resident.name,
                                    creatorFace: result.resident.face,
                                    draftStore: draftStore,
                                    loadOtherResidents: {
                                        let profiles = try await residents.fetchAllResidents(
                                            householdID: result.household.id,
                                            in: result.context
                                        )
                                        
                                        return profiles
                                            .filter { $0.id != result.resident.id }
                                            .sorted {
                                                $0.name.localizedCaseInsensitiveCompare($1.name)
                                                == .orderedAscending
                                            }
                                    },
                                    onFinish: { onFinish(.tasks, result) }
                                )
                            }
                        }
                    }
            }
        }
        .task(id: refreshID) {
            await restore()
        }
        .onReceive(
            NotificationCenter.default.publisher(for: .householdDatabaseDidChange)
        ) { _ in
            if case .waiting = entry {
                refreshID = UUID()
            }
        }
        .alert(
            "Não foi possível salvar o perfil",
            isPresented: Binding(
                get: { submissionError != nil },
                set: { if !$0 { submissionError = nil } }
            )
        ) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(submissionError ?? "")
        }
    }
    
    @ViewBuilder
    private var entryView: some View {
        switch entry {
        case .loading:
            ProgressView("Verificando residência…")
            
        case .host:
            WelcomeView {
                path.append(.tasksIntro)
            }
            
        case .guest(let name, let face):
            VStack(spacing: 24) {
                Spacer()
                
                Text("\(name) te convidou para a sua residência")
                    .font(AppFont.largeTitle)
                    .multilineTextAlignment(.center)
                
                ProfilePhoto(imageName: face.assetName)
                
                Text(name)
                    .font(.headline)
                
                Spacer()
                
                ComponentButton(textButton: "Crie seu perfil") {
                    path.append(.participantProfile)
                }
            }
            .padding()
            
        case .waiting:
            ContentUnavailableView {
                Label("Aguardando a residência", systemImage: "house")
            } description: {
                Text("Seu convite foi aceito. A casa ou o perfil de quem convidou ainda não está disponível.")
            } actions: {
                Button("Verificar novamente") {
                    refreshID = UUID()
                }
            }
            
        case .failed(let message):
            ContentUnavailableView {
                Label("Não foi possível abrir a residência", systemImage: "house")
            } description: {
                Text(message)
            } actions: {
                Button("Tentar novamente") {
                    refreshID = UUID()
                }
            }
        }
    }
    
    private func profile(for role: HouseholdRole) -> some View {
        CreateProfileView(
            draftStore: draftStore,
            continueTitle: role == .owner
            ? "Adicionar membros"
            : "Entrar na residência"
        ) { _, _ in
            guard !isSubmitting else { return }
            isSubmitting = true
            
            Task {
                await submitProfile(for: role)
            }
        }
        .disabled(isSubmitting)
        .navigationBarBackButtonHidden(isSubmitting)
        .overlay {
            if isSubmitting {
                ProgressView("Salvando perfil…")
                    .padding()
                    .background(.regularMaterial, in: .rect(cornerRadius: 12))
            }
        }
    }
    
    @MainActor
    private func restore() async {
        do {
            guard let context = try await resolver.currentContext() else {
                try Task.checkCancellation()
                entry = .host
                return
            }
            
            async let houseRead = households.fetchHousehold(in: context)
            async let residentRead = residents.fetchCurrentResident(in: context)

            let (household, resident) = try await (houseRead, residentRead)
            try Task.checkCancellation()
            
            if let household, let resident, resident.householdID == household.id {
                onFinish(
                    .home,
                    HouseholdSetupResult(
                        role: context.database.databaseScope == .private
                            ? .owner
                            : .participant,
                        context: context,
                        household: household,
                        resident: resident
                    )
                )
                return
            }
            
            if context.database.databaseScope == .private {
                // O host já iniciou a configuração e pode retomá-la no perfil.
                entry = .host
                path = [.tasksIntro, .resultsIntro, .ownerProfile]
                return
            }
            
            guard let household else {
                entry = .waiting
                return
            }
            
            // O ID do administrador aponta para o perfil Leaf de quem convidou.
            let admin: CKRecord
            do {
                admin = try await context.database.record(
                    for: household.adminResidentID
                )
            } catch let error as CKError where error.code == .unknownItem {
                try Task.checkCancellation()
                entry = .waiting
                return
            }
            
            try Task.checkCancellation()
            
            guard let name = admin["name"] as? String,
                  let avatar = admin["avatar"] as? String,
                  let face = Face(rawValue: avatar) else {
                entry = .failed("O perfil de quem convidou está incompleto.")
                return
            }
            
            entry = .guest(name: name, face: face)
        } catch {
            guard !Task.isCancelled else { return }
            entry = .failed(error.leafMessage)
        }
    }
    
    @MainActor
    private func submitProfile(for role: HouseholdRole) async {
        defer { isSubmitting = false }
        
        do {
            guard var draft = draftStore.load(), draft.resident.isComplete else {
                submissionError = "Preencha o nome e escolha uma carinha."
                return
            }
            
            if role == .owner {
                let name = draft.householdName?
                    .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                
                if name.isEmpty {
                    draft.householdName = "Minha residência"
                    draftStore.save(draft)
                }
                
                try await tasks.createHousehold()
            }
            
            let status = try await coordinator.resume()
            try Task.checkCancellation()
            
            switch status {
            case .completed(let result):
                guard result.role == role else {
                    path = []
                    refreshID = UUID()
                    return
                }
                
                if result.role == .owner {
                    // Se voltou de "Adicione Membros" e editou o perfil,
                    // resume() recupera o residente que já existe.
                    var profile = result.resident
                    
                    if profile.name != draft.resident.name ||
                        profile.avatar != draft.resident.avatar ||
                        profile.color != draft.resident.color {
                        profile = try await residents.updateCurrentResident(
                            draft: draft.resident,
                            in: result.context
                        )
                    }
                    
                    setupResult = HouseholdSetupResult(
                        role: result.role,
                        context: result.context,
                        household: result.household,
                        resident: profile
                    )
                    path.append(.addMembers)
                } else {
                    onFinish(.tasks, result)
                }
                
            case .waitingForOwner:
                path = []
                entry = .waiting
                
            case .needsInput:
                submissionError = "Ainda faltam dados para concluir o perfil ou a residência."
                
            case .noHousehold:
                submissionError = "A residência não está disponível nesta conta do iCloud."
            }
        } catch {
            guard !Task.isCancelled else { return }
            submissionError = error.leafMessage
        }
    }
}
