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
    @Default(.showStatusIcon) var showStatusIcon
    @Default(.oldestFirst) var oldestFirst
    @Default(.showOpenAll) var showOpenAll
    @Default(.countUniqueApprovals) var countUniqueApprovals

    @Default(.refreshRate) var refreshRate
    @Default(.buildType) var builtType
    @Default(.counterSelection) var counterSelection
    @Default(.counterByChecks) var counterByChecks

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
            generalTab
                .tabItem{Text("General")}

            categoriesTab
                .tabItem{Text("Categories")}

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

    private var generalTab: some View {
        Grid(alignment: .leadingFirstTextBaseline, horizontalSpacing: 12, verticalSpacing: 12) {
            GridRow {
                Text("Build Information:").gridColumnAlignment(.trailing)
                Picker("", selection: $builtType) {
                    ForEach(BuildType.allCases) { bt in
                        Text(bt.description)
                    }
                }
                .settingsMenu()
            }
            GridRow {
                Text("Show:")
                VStack(alignment: .leading, spacing: 7) {
                    Toggle("Avatar", isOn: $showAvatar)
                    Toggle("Labels", isOn: $showLabels)
                    Toggle("Status icon", isOn: $showStatusIcon)
                    Toggle("Unique approvals", isOn: $countUniqueApprovals)
                        .help("Count each reviewer once, and ignore approvals from reviewers who were asked to review again")
                    Toggle("\"Open all PRs\" when there is more than one", isOn: $showOpenAll)
                    VStack(alignment: .leading, spacing: 3) {
                        Toggle("Menubar number by checks status", isOn: $counterByChecks)
                        HStack(spacing: 8) {
                            Text("Passed").foregroundColor(Color(ChecksStatus.passed.color))
                            Text("Running").foregroundColor(Color(ChecksStatus.running.color))
                            Text("Failed").foregroundColor(Color(ChecksStatus.failed.color))
                        }
                        .font(.footnote)
                        .padding(.leading, 20)
                    }
                }
            }
            GridRow {
                Text("Refresh Rate:")
                Picker("", selection: $refreshRate) {
                    Text("1 minute").tag(1)
                    Text("5 minutes").tag(5)
                    Text("10 minutes").tag(10)
                    Text("15 minutes").tag(15)
                    Text("30 minutes").tag(30)
                }
                .settingsMenu()
            }
            GridRow {
                Text("Launch at login:")
                LaunchAtLogin.Toggle { Text("Open PullBar when you log in") }
            }

            Divider().gridCellUnsizedAxes(.horizontal)

            GridRow {
                Text("Notifications:")
                VStack(alignment: .leading, spacing: 7) {
                    Toggle("Show notification", isOn: $notifyNewPulls)
                        .onChange(of: notifyNewPulls) { enabled in
                            if enabled {
                                UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in }
                            }
                        }
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Toggle("Play sound", isOn: $playSoundOnNewPulls)
                        Picker("", selection: $newPullSound) {
                            ForEach(Self.systemSounds, id: \.self) { Text($0) }
                        }
                        .settingsMenu()
                        .disabled(!playSoundOnNewPulls)
                        .onChange(of: newPullSound) { NSSound(named: $0)?.play() }
                    }
                    Text("For new pull requests in any of your categories. If no notification appears, allow PullBar in System Settings > Notifications.")
                        .font(.footnote)
                        .foregroundColor(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(width: 340, alignment: .leading)
                }
            }

            Divider().gridCellUnsizedAxes(.horizontal)

            GridRow {
                Text("List Order:")
                Picker("", selection: $oldestFirst) {
                    Text("Oldest to newest").tag(true)
                    Text("Newest to oldest").tag(false)
                }
                .settingsMenu()
            }
        }
        .padding()
        .frame(maxWidth: .infinity)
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

private extension View {
    /// Pop-up menus of one width. macOS 26 shrinks them to their text unless told otherwise.
    @ViewBuilder
    func settingsMenu() -> some View {
        let menu = labelsHidden().pickerStyle(MenuPickerStyle())
        if #available(macOS 26, *) {
            menu.buttonSizing(.flexible).frame(width: 160)
        } else {
            menu.frame(width: 160)
        }
    }
}

struct PreferencesView_Previews: PreviewProvider {
    static var previews: some View {
        PreferencesView()
    }
}
