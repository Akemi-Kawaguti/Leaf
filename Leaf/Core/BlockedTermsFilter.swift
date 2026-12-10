//
//  BlockedTermsFilter.swift
//  Leaf
//

import Foundation

/// Finds words about drugs, crimes and weapons in task titles and resident names.
///
/// Before comparing, the filter makes small evasions useless:
/// - Upper case and accents are ignored, so "COCAÍNA" matches "cocaina".
/// - Digits that look like letters are read as letters, so "r0ub4r" matches "roubar".
/// - Repeated letters count once, so "maaaconha" matches "maconha".
/// - Spaced-out letters are joined, so "m a c o n h a" matches "maconha".
///
/// Words are compared whole or by their stem, never as any substring, so
/// household words such as "drogaria", "tráfego", "roupa" and "armário" are
/// accepted. Common words with a household meaning, such as "pó", "bala",
/// "erva", "coca", "bomba", "revolver" and "matar", aren't blocked.
///
/// ```swift
/// BlockedTermsFilter.containsBlockedTerm("Comprar maconha")   // true
/// BlockedTermsFilter.containsBlockedTerm("Ir à drogaria")     // false
/// ```
nonisolated enum BlockedTermsFilter {
    /// Words blocked only when they appear whole.
    static let blockedWords: Set<String> = normalizedSet([
        // Drugs
        "droga", "drogas", "drogado", "drogada", "drogados", "drogadas",
        "crack", "lsd", "mdma", "ecstasy", "extasy", "heroina", "skank",
        "cannabis", "marijuana", "ketamina", "cetamina", "opio", "lolo",
        // Crimes
        "crime", "crimes", "criminoso", "criminosa", "criminosos", "criminosas",
        "bandido", "bandida", "bandidos", "bandidas",
        "ladrao", "ladra", "ladroes", "propina", "propinas",
        // Weapons
        "arma", "armas", "pistola", "pistolas", "fuzil", "fuzis",
        "municao", "municoes", "metralhadora", "metralhadoras",
    ])

    /// Stems blocked at the start of any word, which covers every inflection.
    ///
    /// For example, "roub" blocks "roubo", "roubar" and "roubaram".
    static let blockedStems: [String] = normalizedList([
        // Drugs
        "maconh", "cocain", "anfetamin", "metanfetamin", "haxix",
        "entorpecent", "narcotic",
        // Crimes
        "roub", "furt", "assalt", "sequestr", "estupr", "assassin",
        "homicid", "latrocini", "trafic", "contraband", "extorq", "extors",
        "suborn", "estelionat", "pedofil", "tortur", "chacin",
    ])

    /// Expressions of more than one word.
    static let blockedPhrases: [String] = normalizedList([
        "lanca perfume", "boca de fumo",
    ])

    /// Words also searched in the text with its spaces removed.
    ///
    /// They are long enough not to appear by chance across two ordinary words.
    static let blockedWhenJoined: [String] = normalizedList([
        "maconha", "cocaina", "metanfetamina", "haxixe", "ecstasy",
        "sequestro", "estupro", "assassinato", "traficante", "metralhadora",
    ])

    /// Whether the text contains a blocked word, stem or expression.
    static func containsBlockedTerm(_ text: String) -> Bool {
        let words = normalize(text)
            .split(separator: " ")
            .map(String.init)
            .filter { !$0.isEmpty }

        guard !words.isEmpty else { return false }

        for word in words {
            if blockedWords.contains(word) { return true }
            if blockedStems.contains(where: { word.hasPrefix($0) }) { return true }
        }

        let sentence = " " + words.joined(separator: " ") + " "
        if blockedPhrases.contains(where: { sentence.contains(" \($0) ") }) {
            return true
        }

        let joined = words.joined()
        return blockedWhenJoined.contains(where: { joined.contains($0) })
    }

    /// Prepares text for comparison.
    ///
    /// The result is lower case, without accents or emojis, with look-alike
    /// digits replaced by letters, repeated letters reduced to one and words
    /// separated by single spaces.
    static func normalize(_ text: String) -> String {
        let folded = text
            .folding(options: [.caseInsensitive, .diacriticInsensitive], locale: Locale(identifier: "pt_BR"))
            .lowercased()

        var result = ""
        for character in folded {
            let mapped = lookAlikes[character] ?? character

            if mapped.isLetter, mapped.isASCII {
                if result.last != mapped { result.append(mapped) }
            } else if result.last != " " {
                result.append(" ")
            }
        }

        return result.trimmingCharacters(in: .whitespaces)
    }

    /// Digits and symbols that are often used in place of letters.
    private static let lookAlikes: [Character: Character] = [
        "0": "o", "1": "i", "3": "e", "4": "a", "5": "s", "7": "t", "8": "b", "@": "a", "$": "s",
    ]

    private static func normalizedSet(_ terms: [String]) -> Set<String> {
        Set(terms.map(normalize))
    }

    private static func normalizedList(_ terms: [String]) -> [String] {
        terms.map(normalize)
    }
}
