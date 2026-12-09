//
//  HouseholdTaskIdentityTests.swift
//  Leaf
//
//  Created by Isabella Avelina on 08/12/26.
//


// MARK: - Resumo dos testes
// O que cada teste faz:
// - recordWithoutCreatorHasNoAuthor: registro local sem criador não tem autor.
// - noResidentReturnsAllTasks: sem morador no filtro, devolve todas as tarefas.
// - residentFilterDropsTasksWithoutAuthor: com morador no filtro, tarefas sem autor conhecido são removidas.


import CloudKit
import Foundation
import Testing
@testable import Leaf

@Suite("Household task identity")
struct HouseholdTaskIdentityTests {

    private let accountID = CKRecord.ID(recordName: "_account-1")

    private func makeResident(accountRecordName: String) -> ResidentProfile {
        let zoneID = CKRecordZone.ID(zoneName: "Household", ownerName: CKCurrentUserDefaultName)
        return ResidentProfile(
            id: CKRecord.ID(recordName: "resident-\(accountRecordName)", zoneID: zoneID),
            name: "Ana",
            color: "postItBlue",
            avatar: Face.avatar1.assetName,
            accountRecordName: accountRecordName,
            householdID: CKRecord.ID(recordName: "household", zoneID: zoneID)
        )
    }

    @Test("Registro local sem criador não tem autor")
    func recordWithoutCreatorHasNoAuthor() {
        let name = HouseholdTaskIdentity.authorAccountName(
            of: makeTaskRecord("a"),
            currentAccountID: accountID
        )

        #expect(name == nil)
    }

    @Test("Sem morador, devolve todas as tarefas")
    func noResidentReturnsAllTasks() {
        let tasks = [makeTaskRecord("a"), makeTaskRecord("b")]

        let result = HouseholdTaskIdentity.tasks(tasks, for: nil, currentAccountID: accountID)

        #expect(result.count == 2)
    }

    @Test("Com morador, tarefas sem autor conhecido são filtradas")
    func residentFilterDropsTasksWithoutAuthor() {
        let tasks = [makeTaskRecord("a"), makeTaskRecord("b")]
        let resident = makeResident(accountRecordName: "_account-1")

        let result = HouseholdTaskIdentity.tasks(tasks, for: resident, currentAccountID: accountID)

        #expect(result.isEmpty)
    }
}
