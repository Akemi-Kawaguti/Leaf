//
//  BlockedTermsFilterTests.swift
//  Leaf
//

import Testing
@testable import Leaf

@Suite("Blocked terms filter")
struct BlockedTermsFilterTests {

    @Test("Drug terms are blocked", arguments: [
        "Comprar maconha", "Esconder a cocaína", "Pegar o crack", "Usar drogas",
    ])
    func drugTermsAreBlocked(_ text: String) {
        #expect(BlockedTermsFilter.containsBlockedTerm(text))
    }

    @Test("Crime and weapon terms are blocked in any inflection", arguments: [
        "Roubar o vizinho", "Assalto ao mercado", "Sequestrar alguém",
        "Limpar a arma", "Esconder a pistola", "Traficante da rua",
    ])
    func crimeTermsAreBlocked(_ text: String) {
        #expect(BlockedTermsFilter.containsBlockedTerm(text))
    }

    @Test("Simple evasions are blocked", arguments: [
        "MACONHA", "maaaconha", "r0ub4r", "m a c o n h a", "Cocaina",
    ])
    func evasionsAreBlocked(_ text: String) {
        #expect(BlockedTermsFilter.containsBlockedTerm(text))
    }

    @Test("Household words are not blocked", arguments: [
        "Ir à drogaria", "Lavar a roupa", "Limpar o armário", "Tirar pó",
        "Comprar bala", "Regar a erva doce", "Evitar o tráfego",
        "Lavar a louça", "Comprar coca cola", "Ligar a bomba",
    ])
    func householdWordsAreAllowed(_ text: String) {
        #expect(BlockedTermsFilter.containsBlockedTerm(text) == false)
    }

    @Test("Normalization folds accents, case, look-alike digits and repeated letters")
    func normalization() {
        #expect(BlockedTermsFilter.normalize("CoCAÍÍNA") == "cocaina")
        #expect(BlockedTermsFilter.normalize("r0ub4r") == "roubar")
        #expect(BlockedTermsFilter.normalize("  Lavar   louça ") == "lavar louca")
    }
}
