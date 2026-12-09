//
//  OnboardingDraftTests.swift
//  Leaf
//
//  Created by Isabella Avelina on 08/12/26.
//
//
//  OnboardingDraftExtraTests.swift
//  LeafTests
//

// MARK: - Resumo dos testes
// O que cada teste faz:
// - draftWithAllFieldsIsComplete: rascunho com nome, cor e avatar é completo.
// - draftMissingAnyFieldIsIncomplete: faltando qualquer um dos três campos, o rascunho é incompleto.
// - blankFieldsAreIncomplete: campos só com espaços contam como vazios.
// - profileNameIsTrimmed: profileName apara espaços e guarda nil quando fica em branco.
// - profileFaceDefaultsToAvatar1: sem avatar válido, profileFace usa Avatar1.
// - profileFaceRoundTrips: profileFace guarda e devolve o avatar escolhido.
// - draftCapturesTimeZone: o fuso horário é capturado quando o rascunho é criado.
// - storeSavesLoadsAndClears: o store em UserDefaults grava, lê e apaga o rascunho.

import Foundation
import Testing
@testable import Leaf

/// Testa o rascunho do onboarding (nome, cor, avatar, fuso) e o store que o guarda no UserDefaults.
@Suite("Onboarding draft")
struct OnboardingDraftExtraTests {

    // MARK: - ResidentDraft.isComplete

    /// Verifica que o perfil só é considerado completo quando nome, cor e avatar estão preenchidos.
    @Test("Rascunho completo tem nome, cor e avatar")
    func draftWithAllFieldsIsComplete() {
        let draft = ResidentDraft(name: "Ana", color: "postItBlue", avatar: "Avatar1")

        #expect(draft.isComplete)
    }

    /// Verifica que faltar nome, cor ou avatar (nil) deixa o perfil incompleto.
    @Test("Falta de qualquer campo torna o rascunho incompleto")
    func draftMissingAnyFieldIsIncomplete() {
        #expect(ResidentDraft(name: nil, color: "postItBlue", avatar: "Avatar1").isComplete == false)
        #expect(ResidentDraft(name: "Ana", color: nil, avatar: "Avatar1").isComplete == false)
        #expect(ResidentDraft(name: "Ana", color: "postItBlue", avatar: nil).isComplete == false)
    }

    /// Verifica que campos só com espaços ou quebra de linha contam como vazios.
    @Test("Campos só com espaços contam como vazios")
    func blankFieldsAreIncomplete() {
        #expect(ResidentDraft(name: "   ", color: "postItBlue", avatar: "Avatar1").isComplete == false)
        #expect(ResidentDraft(name: "Ana", color: " ", avatar: "Avatar1").isComplete == false)
        #expect(ResidentDraft(name: "Ana", color: "postItBlue", avatar: "\n").isComplete == false)
    }

    // MARK: - OnboardingDraft

    /// Verifica que profileName remove espaços das pontas e guarda nil quando o nome fica em branco.
    @Test("profileName apara espaços e guarda nil quando fica em branco")
    func profileNameIsTrimmed() {
        var draft = OnboardingDraft()

        draft.profileName = "  Ana  "
        #expect(draft.profileName == "Ana")
        #expect(draft.resident.name == "Ana")

        draft.profileName = "   "
        #expect(draft.profileName == "")
        #expect(draft.resident.name == nil)
    }

    /// Verifica que, sem avatar (ou com um avatar inválido), o rascunho usa Avatar1.
    @Test("profileFace usa Avatar1 quando não há avatar válido")
    func profileFaceDefaultsToAvatar1() {
        var draft = OnboardingDraft()
        #expect(draft.profileFace == .avatar1)

        draft.resident.avatar = "NaoExiste"
        #expect(draft.profileFace == .avatar1)
    }

    /// Verifica que o avatar escolhido é gravado no rascunho e lido de volta igual.
    @Test("profileFace guarda e devolve o avatar escolhido")
    func profileFaceRoundTrips() {
        var draft = OnboardingDraft()

        draft.profileFace = .avatar7

        #expect(draft.profileFace == .avatar7)
        #expect(draft.resident.avatar == "Avatar7")
    }

    /// Verifica que o fuso horário informado na criação do rascunho é mantido.
    @Test("O fuso horário é capturado quando o rascunho é criado")
    func draftCapturesTimeZone() {
        let draft = OnboardingDraft(timeZoneIdentifier: "America/Sao_Paulo")

        #expect(draft.timeZoneIdentifier == "America/Sao_Paulo")
    }

    // MARK: - UserDefaultsOnboardingDraftStore

    /// Verifica o ciclo do store: começa vazio, grava e lê o mesmo rascunho, e depois apaga.
    @Test("O store grava, lê e apaga o rascunho")
    func storeSavesLoadsAndClears() {
        let suite = "leaf.tests.\(UUID().uuidString)"
        defer { UserDefaults(suiteName: suite)?.removePersistentDomain(forName: suite) }
        let store = UserDefaultsOnboardingDraftStore(suiteName: suite)

        #expect(store.load() == nil)

        var draft = OnboardingDraft(householdName: "Casa da Ana", timeZoneIdentifier: "America/Sao_Paulo")
        draft.profileName = "Ana"
        draft.resident.color = "postItBlue"
        draft.profileFace = .avatar3
        store.save(draft)

        #expect(store.load() == draft)

        store.clear()
        #expect(store.load() == nil)
    }
}
