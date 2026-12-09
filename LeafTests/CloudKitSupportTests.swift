//
//  CloudKitSupportTests.swift
//  Leaf
//
//  Created by Isabella Avelina on 08/12/26.
//


// MARK: - Resumo dos testes
// O que cada teste faz (mapeamento de erros do CloudKit para HouseholdRepositoryError):
// - networkErrors: erros de rede viram networkUnavailable.
// - notAuthenticated: conta não autenticada vira notAuthenticated.
// - permissionFailure: falta de permissão vira permissionFailure.
// - zoneDeleted: zona removida vira zoneDeleted.
// - rateLimited: limite de requisições, serviço indisponível e zona ocupada viram rateLimited.
// - unknownItem: vira recordNotFound só quando há o ID do registro.
// - serverRecordChanged: vira saveConflict só quando há o ID do registro.
// - otherCodesArePreserved: outros códigos são preservados em cloudKit(_).
// - zoneValidation: validateZoneMatch aceita a mesma zona e recusa outra.


import CloudKit
import Foundation
import Testing
@testable import Leaf

@Suite("CloudKit error mapping")
struct CloudKitSupportTests {

    private let recordID = CKRecord.ID(
        recordName: "resident-1",
        zoneID: CKRecordZone.ID(zoneName: "Household", ownerName: CKCurrentUserDefaultName)
    )

    @Test("Erros de rede viram networkUnavailable")
    func networkErrors() {
        #expect(CloudKitSupport.mapError(CKError(.networkUnavailable)) == .networkUnavailable)
        #expect(CloudKitSupport.mapError(CKError(.networkFailure)) == .networkUnavailable)
    }

    @Test("Conta não autenticada vira notAuthenticated")
    func notAuthenticated() {
        #expect(CloudKitSupport.mapError(CKError(.notAuthenticated)) == .notAuthenticated)
    }

    @Test("Falta de permissão vira permissionFailure")
    func permissionFailure() {
        #expect(CloudKitSupport.mapError(CKError(.permissionFailure)) == .permissionFailure)
    }

    @Test("Zona removida vira zoneDeleted")
    func zoneDeleted() {
        #expect(CloudKitSupport.mapError(CKError(.zoneNotFound)) == .zoneDeleted)
        #expect(CloudKitSupport.mapError(CKError(.userDeletedZone)) == .zoneDeleted)
    }

    @Test("Limite de requisições vira rateLimited")
    func rateLimited() {
        for code in [CKError.Code.requestRateLimited, .serviceUnavailable, .zoneBusy] {
            guard case .rateLimited = CloudKitSupport.mapError(CKError(code)) else {
                Issue.record("\(code) deveria virar rateLimited")
                continue
            }
        }
    }

    @Test("unknownItem vira recordNotFound só quando há o ID do registro")
    func unknownItem() {
        #expect(
            CloudKitSupport.mapError(CKError(.unknownItem), recordID: recordID)
                == .recordNotFound(recordID)
        )
        #expect(CloudKitSupport.mapError(CKError(.unknownItem)) == .cloudKit(.unknownItem))
    }

    @Test("serverRecordChanged vira saveConflict só quando há o ID do registro")
    func serverRecordChanged() {
        #expect(
            CloudKitSupport.mapError(CKError(.serverRecordChanged), recordID: recordID)
                == .saveConflict(recordID)
        )
        #expect(
            CloudKitSupport.mapError(CKError(.serverRecordChanged))
                == .cloudKit(.serverRecordChanged)
        )
    }

    @Test("Outros códigos são preservados em cloudKit(_)")
    func otherCodesArePreserved() {
        #expect(CloudKitSupport.mapError(CKError(.quotaExceeded)) == .cloudKit(.quotaExceeded))
    }

    @Test("validateZoneMatch aceita a mesma zona e recusa outra")
    func zoneValidation() throws {
        let zoneID = recordID.zoneID
        let otherZoneID = CKRecordZone.ID(zoneName: "Outra", ownerName: CKCurrentUserDefaultName)
        let database = CKContainer.default().privateCloudDatabase
        let context = HouseholdContext(database: database, zoneID: zoneID)

        try CloudKitSupport.validateZoneMatch(recordID: recordID, context: context)

        let foreign = CKRecord.ID(recordName: "x", zoneID: otherZoneID)
        #expect(throws: HouseholdRepositoryError.zoneMismatch(expected: zoneID, actual: otherZoneID)) {
            try CloudKitSupport.validateZoneMatch(recordID: foreign, context: context)
        }
    }
}
