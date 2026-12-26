//
//  GitHubClient.swift
//  issueBar
//
//  Created by Pavel Makhov on 2021-11-09.
//

import Foundation
import Defaults
import Alamofire
import KeychainAccess

public class GitHubClient {
    
    @FromKeychain(.githubToken) var githubToken
    
    /// Fetches open pull requests matching a category's search `filter`, wrapped in
    /// the standard `is:open is:pr ... archived:false` query. Passes nil when the
    /// request fails, so a failure is not mistaken for "no pull requests".
    func getPulls(filter: String, completion:@escaping (([Edge]?) -> Void)) -> Void {

        if (githubToken == "") {
            completion([Edge]())
            return
        }

        let headers: HTTPHeaders = [
            .authorization(bearerToken: githubToken),
            .accept("application/json")
        ]

        let searchQuery = "is:open is:pr \(filter) archived:false"

        let parameters = [
            "query": buildGraphQlQuery(),
            "variables": ["searchQuery": searchQuery]
        ] as [String: Any]

        AF.request(Defaults[.githubApiBaseUrl] + "/graphql", method: .post, parameters: parameters, encoding: JSONEncoding.default, headers: headers)
            .validate(statusCode: 200..<300)
            .responseDecodable(of: GraphQlSearchResp.self, decoder: GithubDecoder()) { response in
                switch response.result {
                case .success(let prs):
                    completion(prs.data.search.edges)
                case .failure(let error):
                    sendNotification(body: error.localizedDescription)
                    completion(nil)
                    print(error)
                }
            }
    }

    private func buildGraphQlQuery() -> String {
        
        var build = ""
        
        switch Defaults[.buildType] {
        case .checks:
            build = """
        commits(last: 1) {
            nodes {
                commit {
                    checkSuites(first: 10) {
                        nodes {
                            app {
                                name
                            }
                            checkRuns(first: 10) {
                                totalCount
                                nodes {
                                    name
                                    conclusion
                                    detailsUrl
                                }
                            }
                        }
                    }
                }
            }
        }
        """
        case .commitStatus:
            build = """
        commits(last: 1) {
            nodes {
                commit {
                    statusCheckRollup {
                        state
                        contexts (first: 20) {
                            nodes {
                                ... on StatusContext {
                                    context
                                    description
                                    state
                                    targetUrl
                                    description
                                }
                                ... on CheckRun {
                                    name
                                    conclusion
                                    detailsUrl
                                    title
                                }
                            }
                        }
                    }
                }
            }
        }
        """
        default:
            build = ""
        }

        
        
        // Only needed to work out which approvals still stand.
        let currentApprovals = Defaults[.countUniqueApprovals] ? """
        latestOpinionatedReviews(first: 50) {
            nodes {
                state
                author {
                    login
                }
                viewerDidAuthor
            }
        }
        reviewRequests(first: 50) {
            nodes {
                requestedReviewer {
                    ... on User {
                        login
                    }
                    ... on Bot {
                        login
                    }
                }
            }
        }
        """ : ""

        return """
        query($searchQuery: String!) {
            search(query: $searchQuery, type: ISSUE, first: 30) {
                issueCount
                edges {
                    node {
                        ... on PullRequest {
                            number
                            createdAt
                            updatedAt
                            title
                            headRefName
                            url
                            deletions
                            additions
                            isDraft
                            isReadByViewer
                            author {
                                login
                                avatarUrl
                            }
                            repository {
                                name
                            }
                             labels(first: 5) {
                                nodes {
                                  name
                                  color
                                }
                              }
                            reviews(states: APPROVED, first: 10) {
                                totalCount
                                edges {
                                    node {
                                        author {
                                            login
                                        }
                                        viewerDidAuthor
                                    }
                                }
                            }
                            # Aliased, so it is there with every Build Information choice, "none" included.
                            checksRollup: commits(last: 1) {
                                nodes {
                                    commit {
                                        statusCheckRollup {
                                            state
                                        }
                                    }
                                }
                            }
                            \(currentApprovals)
                            \(build)
                        }
                    }
                }
            }
        }
        
        
        """
    }
    
    func getUser(completion: @escaping (User?) -> Void) {
        let headers: HTTPHeaders = [
            .authorization(bearerToken: githubToken),
            .contentType("application/json"),
            .accept("application/json")
        ]
        
        AF.request(Defaults[.githubApiBaseUrl] + "/user",
                   method: .get,
                   headers: headers)
        .validate(statusCode: 200..<300)
        .cacheResponse(using: ResponseCacher(behavior: .doNotCache))
        .responseDecodable(of: User.self) { response in
            switch response.result {
            case .success(let repo):
                completion(repo)
            case .failure(let error):
                completion(nil)
                print(error)
            }
        }
    }
    
    func getLatestRelease(completion:@escaping (((LatestRelease?) -> Void))) -> Void {
        let headers: HTTPHeaders = [
            .authorization(bearerToken: githubToken),
            .contentType("application/json"),
            .accept("application/json")
        ]
        AF.request("https://api.github.com/repos/menubar-apps/PullBar/releases/latest",
                   method: .get,
                   encoding: JSONEncoding.default,
                   headers: headers)
            .validate(statusCode: 200..<300)
            .responseDecodable(of: LatestRelease.self) { response in
                switch response.result {
                case .success(let latestRelease):
                    completion(latestRelease)
                case .failure(let error):
                    completion(nil)
                    if let data = response.data {
                        let json = String(data: data, encoding: String.Encoding.utf8)
//                            print("Failure Response: \(json)")
                    }
                    sendNotification(body: error.localizedDescription)
                }
            }
    }
}

class GithubDecoder: JSONDecoder {
    let dateFormatter = DateFormatter()
    
    override init() {
        super.init()
        dateDecodingStrategy = .iso8601
    }
}
