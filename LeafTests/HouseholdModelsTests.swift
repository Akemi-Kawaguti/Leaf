//
//  HouseholdModelsTests.swift
//  Leaf
//
//  Created by Isabella Avelina on 08/12/26.
//

// MARK: - Resumo dos testes
// O que cada teste faz:
// - validTimeZone: um identificador de fuso válido vira TimeZone.
// - invalidTimeZone: um identificador de fuso inválido lança invalidTimeZone.
// - unknownAvatarFallsBack: avatar desconhecido cai em Avatar1.
// - repeatDaysAreStoredSorted: makeTaskRecord guarda os dias de repetição em ordem alfabética.
// - nilScheduledDateIsNotStored: rascunho sem data não grava data agendada no registro.


import CloudKit
import Foundation
import Testing
@testable import Leaf

@Suite("Household models")
struct HouseholdModelsTests {

    private let zoneID = CKRecordZone.ID(zoneName: "Household", ownerName: CKCurrentUserDefaultName)

    private func makeHousehold(timeZoneIdentifier: String) -> HouseholdInfo {
        HouseholdInfo(
            id: CKRecord.ID(recordName: "household", zoneID: zoneID),
            name: "Casa",
            createdAt: Date(),
            adminResidentID: CKRecord.ID(recordName: "resident-1", zoneID: zoneID),
            timeZoneIdentifier: timeZoneIdentifier
        )
    }

    @Test("Um identificador de fuso válido é convertido em TimeZone")
    func validTimeZone() throws {
        let household = makeHousehold(timeZoneIdentifier: "America/Sao_Paulo")

        #expect(try household.timeZone.identifier == "America/Sao_Paulo")
    }

    @Test("Um identificador de fuso inválido lança invalidTimeZone")
    func invalidTimeZone() {
        let household = makeHousehold(timeZoneIdentifier: "Marte/Olympus")

        #expect(throws: HouseholdRepositoryError.invalidTimeZone(identifier: "Marte/Olympus")) {
            _ = try household.timeZone
        }
    }

    @Test("Avatar desconhecido cai em Avatar1")
    func unknownAvatarFallsBack() {
        let profile = ResidentProfile(
            id: CKRecord.ID(recordName: "resident-1", zoneID: zoneID),
            name: "Ana",
            color: "postItBlue",
            avatar: "NaoExiste",
            accountRecordName: "_account-1",
            householdID: CKRecord.ID(recordName: "household", zoneID: zoneID)
        )

        #expect(profile.face == .avatar1)
    }

    @Test("makeTaskRecord guarda os dias de repetição em ordem alfabética")
    func repeatDaysAreStoredSorted() {
        let repository = CloudKitTaskRepository()
        let draft = ChoreDraft(
            title: "Lixo",
            iconKey: "Trash",
            scheduledDate: nil,
            isPriority: false,
            repeatDays: [.wednesday, .monday, .friday]
        )

        let record = repository.makeTaskRecord(
            from: draft,
            id: CKRecord.ID(recordName: "t", zoneID: zoneID)
        )

        #expect(record["repeatDays"] as? [String] == ["friday", "monday", "wednesday"])
    }

    @Test("Um rascunho sem data limpa a data agendada do registro")
    func nilScheduledDateIsNotStored() {
        let repository = CloudKitTaskRepository()
        let draft = ChoreDraft(
            title: "Lixo",
            iconKey: "Trash",
            scheduledDate: nil,
            isPriority: false,
            repeatDays: []
        )

        let record = repository.makeTaskRecord(
            from: draft,
            id: CKRecord.ID(recordName: "t", zoneID: zoneID)
        )

        #expect(record["scheduledDate"] == nil)
    }
}
