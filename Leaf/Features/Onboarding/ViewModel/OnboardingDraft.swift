//
//  OnboardingDraft.swift
//  Leaf
//
//  Created by Tais Akemi Kawaguti on 08/12/26.
//

import Foundation

/// Data typed during onboarding, kept on the device until it can be saved.
///
/// The profile can be filled in before the app knows which database and zone
/// it belongs to (a resident may open an invitation before finishing their
/// profile). A draft is not a saved record: only `HouseholdSetupCoordinator`
/// turns it into CloudKit records, and it clears the draft once both exist.
struct OnboardingDraft: Codable, Equatable, Sendable {
    /// The resident's own profile fields.
    var resident: ResidentDraft

    /// The household name. Only the owner needs it, and only while the
    /// household record does not exist yet.
    var householdName: String?

    /// Identifier of the household time zone, captured when the draft is made
    /// so that a later retry does not depend on where the phone is then.
    var timeZoneIdentifier: String

    /// Creates a draft.
    ///
    /// - Parameters:
    ///   - resident: The profile fields typed so far.
    ///   - householdName: The household name, if the user is the owner.
    ///   - timeZoneIdentifier: The household time zone. Defaults to the device time zone.
    init(
        resident: ResidentDraft = ResidentDraft(name: nil, color: nil, avatar: nil),
        householdName: String? = nil,
        timeZoneIdentifier: String = TimeZone.current.identifier
    ) {
        self.resident = resident
        self.householdName = householdName
        self.timeZoneIdentifier = timeZoneIdentifier
    }

    /// The profile name, as typed by the user.
    ///
    /// Reading returns an empty string when there is no name. Setting trims
    /// the value, and stores `nil` in the resident draft when it is blank.
    var profileName: String {
        get { resident.name ?? "" }
        set {
            let trimmed = newValue.trimmingCharacters(in: .whitespacesAndNewlines)
            resident.name = trimmed.isEmpty ? nil : trimmed
        }
    }

    /// The avatar chosen on the profile screen.
    ///
    /// Reading returns ``Face/avatar1`` when no valid avatar is stored.
    /// Writing also sets ``ResidentDraft/color`` to the avatar's post-it color.
    var profileFace: Face {
        get {
            guard let avatar = resident.avatar, let face = Face(rawValue: avatar) else {
                return .avatar1
            }
            return face
        }
        set {
            resident.avatar = newValue.assetName
            // The color always follows the avatar, so the two cannot disagree.
            resident.color = newValue.postItColor
        }
    }
}

extension ResidentDraft {

    /// Whether name, color and avatar are all present and not blank.
    ///
    /// The same rule the repository applies before creating a profile. The UI
    /// can use it to enable a "continue" button.
    var isComplete: Bool {
        [name, color, avatar].allSatisfy { value in
            guard let value else { return false }
            return !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }
    }
}

/// Keeps a single onboarding draft between launches.
protocol OnboardingDraftStoring: Sendable {

    /// The stored draft, or `nil` if there is none or it cannot be read.
    func load() -> OnboardingDraft?

    /// Replaces the stored draft.
    func save(_ draft: OnboardingDraft)

    /// Removes the stored draft.
    func clear()
}

/// Stores the draft as JSON in `UserDefaults`.
///
/// Holds a name, a color key and an avatar key, so nothing sensitive is kept.
struct UserDefaultsOnboardingDraftStore: OnboardingDraftStoring {

    /// The defaults suite, or `nil` for the standard defaults.
    private let suiteName: String?
    /// The key under which the draft is stored.
    private let key: String

    /// - Parameters:
    ///   - suiteName: A defaults suite. `nil` uses the standard defaults.
    ///     Tests pass a unique suite.
    ///   - key: The defaults key.
    init(suiteName: String? = nil, key: String = "leaf.onboardingDraft") {
        self.suiteName = suiteName
        self.key = key
    }

    /// The defaults that store the draft.
    private var defaults: UserDefaults {
        suiteName.flatMap { UserDefaults(suiteName: $0) } ?? .standard
    }

    /// The stored draft, or `nil` if there is none or it cannot be read.
    func load() -> OnboardingDraft? {
        guard let data = defaults.data(forKey: key) else {
            return nil
        }

        return try? JSONDecoder().decode(OnboardingDraft.self, from: data)
    }

    /// Replaces the stored draft.
    func save(_ draft: OnboardingDraft) {
        guard let data = try? JSONEncoder().encode(draft) else {
            return
        }

        defaults.set(data, forKey: key)
    }

    /// Removes the stored draft.
    func clear() {
        defaults.removeObject(forKey: key)
    }
}
