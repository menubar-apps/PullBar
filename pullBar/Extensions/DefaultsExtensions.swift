//
//  DefaultsExtensions.swift
//  issueBar
//
//  Created by Pavel Makhov on 2021-11-10.
//

import Foundation
import Defaults

extension Defaults.Keys {
    static let githubApiBaseUrl = Key<String>("githubApiBaseUrl", default: "https://api.github.com")

    // Legacy keys, kept only so preferences from older versions can be migrated
    // into `categories` / `counterSelection`.
    static let legacyAdditionalQuery = Key<String>("githubAdditionalQuery", default: "")
    static let showAssigned = Key<Bool>("showAssigned", default: false)
    static let showCreated = Key<Bool>("showCreated", default: false)
    static let showRequested = Key<Bool>("showRequested", default: true)
    static let legacyCounterType = Key<String>("counterType", default: "reviewRequested")

    // Ordered list of categories the user has added. Order determines the order
    // sections appear in the menubar menu.
    static let categories = Key<[SearchCategory]>("categories", default: SearchCategory.defaultCategories)
    // Bumped when the categories storage format changes so migrations run once.
    static let categoriesSchemaVersion = Key<Int>("categoriesSchemaVersion", default: 0)

    static let showAvatar = Key<Bool>("showAvatar", default: false)
    static let showLabels = Key<Bool>("showLabels", default: true)
    // The outcome of a pull request's checks, see `ChecksStatus`.
    static let showStatusIcon = Key<Bool>("showStatusIcon", default: true)
    // By creation date, in the menu and for "Open all PRs". False is newest first.
    static let oldestFirst = Key<Bool>("oldestFirst", default: true)
    // "Open all PRs" at the top of the menu, when it lists more than one.
    static let showOpenAll = Key<Bool>("showOpenAll", default: true)
    static let countUniqueApprovals = Key<Bool>("countUniqueApprovals", default: false)

    static let refreshRate = Key<Int>("refreshRate", default: 5)
    static let buildType = Key<BuildType>("buildType", default: .none)
    // Which count is shown next to the menubar icon: the id of a category, or
    // `counterNone`.
    static let counterSelection = Key<String>("counterSelection", default: BuiltinTemplate.reviewRequested.seedId)
    // Splits that count into passed, running and failed checks, see `ChecksStatus`.
    static let counterByChecks = Key<Bool>("counterByChecks", default: false)

    static let notifyNewPulls = Key<Bool>("notifyNewPulls", default: false)
    static let playSoundOnNewPulls = Key<Bool>("playSoundOnNewPulls", default: false)
    // A name from /System/Library/Sounds, played with NSSound(named:).
    static let newPullSound = Key<String>("newPullSound", default: "Glass")

    // Hidden from the menu, the counter and notifications.
    static let ignoredPulls = Key<[PullSummary]>("ignoredPulls", default: [])
}

/// Enough of a pull request to list it in Preferences, even after it drops out of search results.
struct PullSummary: Codable, Defaults.Serializable, Hashable {
    var url: URL
    var title: String
    var repository: String
    var number: Int
}

extension KeychainKeys {
    static let githubToken: KeychainAccessKey = KeychainAccessKey(key: "githubToken")
}

/// A named GitHub search that becomes a section in the menu. Categories are added
/// by the user (optionally seeded from a builtin template) and are freely
/// editable, reorderable, and deletable.
struct SearchCategory: Codable, Defaults.Serializable, Identifiable, Hashable {
    var id: String
    var name: String
    var filter: String
    /// When true the category renders as a single collapsible menu item
    /// ("Name (12) ▸") whose submenu holds the pull requests, instead of listing
    /// them inline.
    var asSubmenu: Bool

    init(id: String, name: String, filter: String, asSubmenu: Bool = false) {
        self.id = id
        self.name = name
        self.filter = filter
        self.asSubmenu = asSubmenu
    }

    // Custom decoding so categories stored before `asSubmenu` existed still
    // decode (missing key defaults to false) rather than failing and wiping the
    // user's saved list.
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(String.self, forKey: .id)
        name = try container.decode(String.self, forKey: .name)
        filter = try container.decode(String.self, forKey: .filter)
        asSubmenu = try container.decodeIfPresent(Bool.self, forKey: .asSubmenu) ?? false
    }

    var displayName: String {
        name.isEmpty ? "(unnamed)" : name
    }

    // MARK: - Counter selection tokens

    /// No count shown next to the menubar icon.
    static let counterNone = ""

    // MARK: - Defaults

    /// The list a fresh install starts with, matching the previous default of
    /// showing only review requests.
    static let defaultCategories: [SearchCategory] = [
        BuiltinTemplate.reviewRequested.makeSeedCategory(),
    ]
}

/// Predefined starting points offered by the "+" menu on the Categories tab.
/// Once added they become ordinary categories the user can rename or re-query.
enum BuiltinTemplate: String, CaseIterable, Identifiable {
    case assigned
    case created
    case reviewRequested
    case userReviewRequested

    var id: String { rawValue }

    var name: String {
        switch self {
        case .assigned: return "Assigned"
        case .created: return "Created"
        case .reviewRequested: return "Review Requested"
        case .userReviewRequested: return "Review Requested (Direct)"
        }
    }

    var filter: String {
        switch self {
        case .assigned: return "assignee:@me"
        case .created: return "author:@me"
        case .reviewRequested: return "review-requested:@me"
        case .userReviewRequested: return "user-review-requested:@me"
        }
    }

    /// Stable id used for categories created by the defaults and the legacy migration.
    var seedId: String {
        switch self {
        case .assigned: return "seed-assigned"
        case .created: return "seed-created"
        case .reviewRequested: return "seed-review-requested"
        case .userReviewRequested: return "seed-user-review-requested"
        }
    }

    func makeCategory(id: String) -> SearchCategory {
        SearchCategory(id: id, name: name, filter: filter)
    }

    func makeSeedCategory() -> SearchCategory {
        makeCategory(id: seedId)
    }
}

enum BuildType: String, Defaults.Serializable, CaseIterable, Identifiable {
    case checks
    case commitStatus
    case none

    var id: Self { self }

    var description: String {

        switch self {
        case .checks:
            return "Checks"
        case .commitStatus:
            return "Commit statuses"
        case .none:
            return "None"
        }
    }
}
