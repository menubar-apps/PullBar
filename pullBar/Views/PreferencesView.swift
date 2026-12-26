//
//  GeneralTab.swift
//  issueBar
//
//  Created by Pavel Makhov on 2021-11-14.
//

import SwiftUI
import Defaults
import KeychainAccess
import LaunchAtLogin
import UserNotifications

struct PreferencesView: View {

    @Default(.githubApiBaseUrl) var githubApiBaseUrl
    @FromKeychain(.githubToken) var githubToken

    @Default(.categories) var categories

    @Default(.showAvatar) var showAvatar
    @Default(.showLabels) var showLabels
    @Default(.countUniqueApprovals) var countUniqueApprovals

    @Default(.refreshRate) var refreshRate
    @Default(.buildType) var builtType
    @Default(.counterSelection) var counterSelection

    @Default(.notifyNewPulls) var notifyNewPulls
    @Default(.playSoundOnNewPulls) var playSoundOnNewPulls
    @Default(.newPullSound) var newPullSound

    @Default(.ignoredPulls) var ignoredPulls
    // Pull requests from the last refresh; ignored ones are filtered out when listed.
    var pulls: [PullSummary] = []

    @State private var showGhAlert = false

    @StateObject private var githubTokenValidator = GithubTokenValidator()
//    @ObservedObject private var launchAtLogin = LaunchAtLogin.observable

    var body: some View {

        TabView {
            Form {
                HStack(alignment: .center) {
                    Text("Build Information:").frame(width: 120, alignment: .trailing)
                    Picker("", selection: $builtType, content: {
                        ForEach(BuildType.allCases) { bt in
                            Text(bt.description)
                        }
                    })
                    .labelsHidden()
                    .pickerStyle(RadioGroupPickerStyle())
                    .frame(width: 120)
                }

                HStack(alignment: .center) {
                    Text("Show Avatar:").frame(width: 120, alignment: .trailing)
                    Toggle("", isOn: $showAvatar)
                }

                HStack(alignment: .center) {
                    Text("Show Labels:").frame(width: 120, alignment: .trailing)
                    Toggle("", isOn: $showLabels)
                }

                HStack(alignment: .center) {
                    Text("Unique approvals:").frame(width: 120, alignment: .trailing)
                    Toggle("", isOn: $countUniqueApprovals)
                        .help("Count each reviewer once, and ignore approvals from reviewers who were asked to review again")
                }

                HStack(alignment: .center) {
                    Text("Refresh Rate:").frame(width: 120, alignment: .trailing)
                    Picker("", selection: $refreshRate, content: {
                        Text("1 minute").tag(1)
                        Text("5 minutes").tag(5)
                        Text("10 minutes").tag(10)
                        Text("15 minutes").tag(15)
                        Text("30 minutes").tag(30)
                    }).labelsHidden()
                        .pickerStyle(MenuPickerStyle())
                        .frame(width: 100)
                }

                HStack(alignment: .center) {
                    Text("Launch at login:").frame(width: 120, alignment: .trailing)
                    LaunchAtLogin.Toggle {
                        Text("")
                    }
                }

            }
            .padding(8)
            .frame(maxWidth: .infinity)
            .tabItem{Text("General")}

            categoriesTab
                .tabItem{Text("Categories")}

            notificationsTab
                .tabItem{Text("Notifications")}

            ignoredTab
                .tabItem{Text("Ignored")}

            Form {
                HStack(alignment: .center) {
                    Text("API Base URL:").frame(width: 120, alignment: .trailing)
                    TextField("", text: $githubApiBaseUrl)
                        .textFieldStyle(RoundedBorderTextFieldStyle())
                        .disableAutocorrection(true)
                        .textContentType(.password)
                        .frame(width: 200)
                }
                HStack(alignment: .center) {
                    Text("Token:").frame(width: 120, alignment: .trailing)
                    VStack(alignment: .leading) {
                        HStack() {
                            SecureField("", text: $githubToken)
                                .textFieldStyle(RoundedBorderTextFieldStyle())
                                .overlay(
                                    Image(systemName: githubTokenValidator.iconName).foregroundColor(githubTokenValidator.iconColor)
                                        .frame(maxWidth: .infinity, alignment: .trailing)
                                        .padding(.trailing, 8)
                                )
                                .frame(width: 380)
                                .onChange(of: githubToken) { _ in
                                    githubTokenValidator.validate()
                                }
                            Button {
                                githubTokenValidator.validate()
                            } label: {
                                Image(systemName: "repeat")
                            }
                            .help("Retry")
                        }
                        Text("[Generate](https://github.com/settings/tokens/new?scopes=repo) a personal access token, make sure to select **repo** scope")
                            .font(.footnote)
                            .padding(.leading, 8)
                            .foregroundColor(.secondary)
                    }
                }
            }
            .padding()
            .frame(maxWidth: .infinity)
            .onAppear() {
                githubTokenValidator.validate()
            }
            .tabItem{Text("Authentication")}

        }
        .frame(width: 780)
        .padding()

    }

    /// Categories management tab: a scrollable, reorderable list of categories
    /// with per-row name/filter editing and deletion, plus a "+" menu to add
    /// builtin templates or a blank custom category.
    private var categoriesTab: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Categories appear in the menu in this order. Drag to reorder. Tick Menubar to show a category's count next to the icon.")
                .font(.subheadline)
                .foregroundColor(.secondary)

            List {
                HStack(spacing: 8) {
                    Color.clear.frame(width: 16, height: 1)
                    Text("Category name").frame(width: 150, alignment: .leading)
                    Text("Search query").frame(maxWidth: .infinity, alignment: .leading)
                    Text("Show in").frame(width: 120, alignment: .leading)
                    Text("Menubar").frame(width: 60, alignment: .center)
                    Color.clear.frame(width: 24, height: 1)
                }
                .font(.caption)
                .foregroundColor(.secondary)

                ForEach($categories) { $category in
                    HStack(spacing: 8) {
                        Image(systemName: "line.3.horizontal")
                            .frame(width: 16)
                            .foregroundColor(.secondary)
                            .help("Drag to reorder")
                        TextField("name", text: $category.name)
                            .textFieldStyle(RoundedBorderTextFieldStyle())
                            .frame(width: 150)
                        TextField("filter, e.g. review-requested:@me", text: $category.filter)
                            .textFieldStyle(RoundedBorderTextFieldStyle())
                            .frame(maxWidth: .infinity)
                        Picker("", selection: $category.asSubmenu) {
                            Text("Main menu").tag(false)
                            Text("Submenu").tag(true)
                        }
                        .labelsHidden()
                        .pickerStyle(MenuPickerStyle())
                        .frame(width: 120)
                        .help("Where this category's pull requests appear in the menu")
                        Toggle("", isOn: Binding(
                            get: { counterSelection == category.id },
                            set: { counterSelection = $0 ? category.id : SearchCategory.counterNone }
                        ))
                        .labelsHidden()
                        .frame(width: 60)
                        .help("Show this category's count next to the menubar icon")
                        Button {
                            if counterSelection == category.id {
                                counterSelection = SearchCategory.counterNone
                            }
                            categories.removeAll { $0.id == category.id }
                        } label: {
                            Image(systemName: "trash")
                        }
                        .buttonStyle(BorderlessButtonStyle())
                        .frame(width: 24)
                        .help("Delete category")
                    }
                    .padding(.vertical, 2)
                }
                .onMove { indices, newOffset in
                    categories.move(fromOffsets: indices, toOffset: newOffset)
                }
            }
            .frame(height: 260)

            HStack(spacing: 8) {
                Menu {
                    ForEach(BuiltinTemplate.allCases) { template in
                        Button(template.name) {
                            categories.append(template.makeCategory(id: UUID().uuidString))
                        }
                    }
                    Divider()
                    Button("Custom") {
                        categories.append(SearchCategory(id: UUID().uuidString, name: "", filter: ""))
                    }
                } label: {
                    Image(systemName: "plus")
                }
                .frame(width: 60)

                Text("`@me` in a filter means the GitHub user who owns the token, e.g. `author:@me`. See the GitHub [search documentation](https://docs.github.com/en/search-github/searching-on-github/searching-issues-and-pull-requests#search-for-my-issues-and-pull-requests).")
                    .font(.footnote)
                    .foregroundColor(.secondary)
                Spacer()
            }
        }
        .padding()
        .frame(maxWidth: .infinity)
    }

    private var notificationsTab: some View {
        Form {
            HStack(alignment: .center) {
                Text("Show Notification:").frame(width: 120, alignment: .trailing)
                Toggle("", isOn: $notifyNewPulls)
                    .onChange(of: notifyNewPulls) { enabled in
                        if enabled {
                            UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in }
                        }
                    }
            }

            HStack(alignment: .center) {
                Text("Play Sound:").frame(width: 120, alignment: .trailing)
                Toggle("", isOn: $playSoundOnNewPulls)
                Picker("", selection: $newPullSound) {
                    ForEach(Self.systemSounds, id: \.self) { Text($0) }
                }
                .labelsHidden()
                .pickerStyle(MenuPickerStyle())
                .frame(width: 140)
                .disabled(!playSoundOnNewPulls)
                .onChange(of: newPullSound) { NSSound(named: $0)?.play() }
            }

            Text("PullBar alerts you when a new pull request shows up in any of your categories. If no notification appears, allow PullBar in System Settings > Notifications.")
                .font(.footnote)
                .foregroundColor(.secondary)
                .padding(.top, 8)
        }
        .padding()
        .frame(maxWidth: .infinity)
    }

    private var ignoredTab: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Ignored pull requests are hidden from the menu, the menubar count and notifications.")
                .font(.subheadline)
                .foregroundColor(.secondary)

            Text("Pull requests").font(.headline)
            pullList(pulls.filter { pull in !ignoredPulls.contains { $0.url == pull.url } }, empty: "No other pull requests in your categories", button: "Ignore") {
                ignoredPulls.append($0)
            }

            Text("Ignored").font(.headline)
            pullList(ignoredPulls, empty: "No ignored pull requests", button: "Unignore") { pull in
                ignoredPulls.removeAll { $0.url == pull.url }
            }
        }
        .padding()
        .frame(maxWidth: .infinity)
    }

    private func pullList(_ list: [PullSummary], empty: String, button: String, action: @escaping (PullSummary) -> Void) -> some View {
        List(list, id: \.url) { pull in
            HStack(spacing: 8) {
                Link(pull.title, destination: pull.url)
                    .lineLimit(1)
                    .help(pull.url.absoluteString)
                Text("\(pull.repository) #\(pull.number)")
                    .foregroundColor(.secondary)
                    .lineLimit(1)
                Spacer()
                Button(button) { action(pull) }
            }
        }
        .frame(height: 130)
        .overlay {
            if list.isEmpty {
                Text(empty).foregroundColor(.secondary)
            }
        }
    }

    private static let systemSounds = ((try? FileManager.default.contentsOfDirectory(atPath: "/System/Library/Sounds")) ?? [])
        .map { ($0 as NSString).deletingPathExtension }
        .sorted()
}

struct PreferencesView_Previews: PreviewProvider {
    static var previews: some View {
        PreferencesView()
    }
}
