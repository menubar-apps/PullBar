//
//  GitHubDtos.swift
//  issueBar
//
//  Created by Pavel Makhov on 2021-11-10.
//

import AppKit

struct GraphQlSearchResp: Codable {
    var data: Data
    
    enum CodingKeys: String, CodingKey {
        case data
    }
}

struct Data: Codable {
    var search: Search

    enum CodingKeys: String, CodingKey {
        case search
    }
}

struct Search: Codable {
    var edges: [Edge]
    var issueCount: Int
    
    enum CodingKeys: String, CodingKey {
        case edges
        case issueCount
    }
}

struct Edges: Codable {
    var edge: [Edge]
    
    enum CodingKeys: String, CodingKey {
        case edge
    }
}

struct Edge: Codable {
    var node: Pull

    enum CodingKeys: String, CodingKey {
        case node
    }
}

struct Pull: Codable {
    var url: URL
    var updatedAt: Date
    var createdAt: Date
    var title: String
    var number: Int
    var deletions: Int?
    var additions: Int?
    var reviews: Review
    var latestOpinionatedReviews: Nodes<OpinionatedReview>?
    var reviewRequests: Nodes<ReviewRequest>?
    var author: User?
    var repository: Repository
    var commits: CommitsNodes?
    var checksRollup: CommitsNodes?
    var labels: Nodes<Label>
    var isDraft: Bool
    var isReadByViewer: Bool

    var checksStatus: ChecksStatus {
        ChecksStatus(state: checksRollup?.nodes.first?.commit.statusCheckRollup?.state)
    }
    
    enum CodingKeys: String, CodingKey {
        case url
        case updatedAt
        case createdAt
        case title
        case number
        case deletions
        case additions
        case reviews
        case latestOpinionatedReviews
        case reviewRequests
        case author
        case repository
        case commits
        case checksRollup
        case labels
        case isDraft
        case isReadByViewer
    }
}


struct Nodes<T: Codable & Hashable>: Codable, Hashable {
    var nodes: [T]
    
    enum CodingKeys: String, CodingKey {
        case nodes
    }
}

struct Review: Codable {
    var totalCount: Int
    var edges: [UserEdge]
    
    enum CodingKeys: String, CodingKey {
        case totalCount
        case edges
    }
}

struct UserEdge: Codable {
    var node: UserNode
    
    enum CondigKeys: String, CodingKey {
        case node
    }
}

struct UserNode: Codable {
    var author: User?
    var viewerDidAuthor: Bool

    enum CodingKeys: String, CodingKey {
        case author
        case viewerDidAuthor
    }
}

struct OpinionatedReview: Codable, Hashable {
    var state: String
    var author: Reviewer?
    var viewerDidAuthor: Bool
}

struct ReviewRequest: Codable, Hashable {
    var requestedReviewer: Reviewer?
}

/// A review author or requested reviewer. `login` is absent for requested teams.
struct Reviewer: Codable, Hashable {
    var login: String?
}

extension Pull {
    /// Latest approve / request-changes review of each reviewer that is still an
    /// approval, leaving out reviewers who have since been asked to review again.
    var currentApprovals: [OpinionatedReview] {
        let reRequested = Set((reviewRequests?.nodes ?? []).compactMap { $0.requestedReviewer?.login })

        return (latestOpinionatedReviews?.nodes ?? []).filter { review in
            guard review.state == "APPROVED" else { return false }
            guard let login = review.author?.login else { return true }
            return !reRequested.contains(login)
        }
    }
}

struct User: Codable {
    var login: String
    var avatarUrl: URL?
    
    enum CodingKeys: String, CodingKey {
        case login
        case avatarUrl
    }
    
    static var ghost: User {
        return User(login: "ghost", avatarUrl: nil)
    }
}

struct Repository: Codable {
    var name: String
    
    enum CodingKeys: String, CodingKey {
        case name
    }
}

struct CommitsNodes: Codable {
    var nodes: [Commit]

    enum CodingKeys: String, CodingKey {
        case nodes
    }
}

struct Commit: Codable, Hashable {
    var commit: CheckSuites
    
    enum CodingKeys: String, CodingKey {
        case commit
    }
}

struct CheckSuites: Codable, Hashable {
    var checkSuites: CheckSuitsNodes?
    var statusCheckRollup: StatusCheckRollup?
    
    enum CodingKeys: String, CodingKey {
        case checkSuites
        case statusCheckRollup
    }
}


struct CheckSuitsNodes: Codable, Hashable {
    var nodes: [CheckSuit]

    enum CodingKeys: String, CodingKey {
        case nodes
    }
}

struct App: Codable, Hashable {
    var name: String?
    enum CodingKeys: String, CodingKey {
        case name
    }
}

struct CheckSuit: Codable, Hashable {
    var app: App?
    var checkRuns: CheckRun
    
    enum CodingKeys: String, CodingKey {
        case checkRuns
        case app
    }
}

struct CheckRun: Codable, Hashable {
    var totalCount: Int
    var nodes: [Check]
    
    enum CodingKeys: String, CodingKey {
        case totalCount
        case nodes
    }
}

struct Check: Codable, Hashable {
    var name: String
    var conclusion: String?
    var detailsUrl: URL
    
    enum CodingKeys: String, CodingKey {
        case name
        case conclusion
        case detailsUrl
    }
}

struct LatestRelease: Codable {
    
    var name: String
    var assets: [Asset]
    
    enum CodingKeys: String, CodingKey {
        case name
        case assets
    }
}

struct Asset: Codable {
    var name: String
    var browserDownloadUrl: String
    
    enum CodingKeys: String, CodingKey {
        case name
        case browserDownloadUrl = "browser_download_url"
    }
}

struct Label: Codable, Hashable {
    var name: String
    var color: String
    
    enum CodingKeys: String, CodingKey {
        case name
        case color
    }
}

struct StatusCheckRollup: Codable, Hashable {
    var state: String
    var contexts: ContextNodes?
    
    enum CodingKeys: String, CodingKey {
        case state
        case contexts
    }
}

/// The outcome of all checks of a pull request, in the order the menubar counts them.
enum ChecksStatus: String, CaseIterable {
    case passed
    case running
    case failed

    /// `state` is GitHub's `StatusState`, nil for a pull request without checks: nothing holds that one back.
    init(state: String?) {
        switch state {
        case "FAILURE", "ERROR": self = .failed
        case "PENDING", "EXPECTED": self = .running
        default: self = .passed
        }
    }

    /// The colors of the status dot on github.com, in light and dark mode.
    var color: NSColor {
        let (light, dark): (String, String)
        switch self {
        case .passed: (light, dark) = ("1a7f37", "3fb950")
        case .running: (light, dark) = ("9a6700", "d29922")
        case .failed: (light, dark) = ("d1242f", "f85149")
        }
        return NSColor(name: nil) {
            hexColor(hex: $0.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? dark : light)
        }
    }

    var icon: NSImage? {
        let symbol: String
        switch self {
        case .passed: symbol = "checkmark.circle"
        case .running: symbol = "clock"
        case .failed: symbol = "xmark.circle"
        }
        guard let image = NSImage(systemSymbolName: symbol, accessibilityDescription: nil)?
            .withSymbolConfiguration(.init(pointSize: 15, weight: .medium).applying(.init(paletteColors: [color]))) else { return nil }
        // Drawn into a plain image, as a menu shrinks symbols.
        let icon = NSImage(size: image.size, flipped: false) { image.draw(in: $0); return true }
        icon.accessibilityDescription = "Checks \(rawValue)"
        return icon
    }
}

struct ContextNodes: Codable, Hashable {
    var nodes: [ContextNode]
    
    enum CodingKeys: String, CodingKey {
        case nodes
    }
}

struct ContextNode: Codable, Hashable {
    var name: String?
    var context: String?
    var conclusion: String?
    var state: String?
    var title: String?
    var description: String?
    var detailsUrl: URL?
    var targetUrl: String?
    
    enum CodingKeys: String, CodingKey {
        case name
        case context
        case conclusion
        case state
        case title
        case description
        case detailsUrl
        case targetUrl
    }
}

