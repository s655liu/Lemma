// LemmaApp.swift
// Native iOS 17+ SwiftUI Entry Point for Lemma with App Group sync & deep-link routing.

import SwiftUI

@main
struct LemmaApp: App {
    @StateObject private var store = AppGroupStore.shared
    @Environment(\.scenePhase) private var scenePhase

    @State private var selectedTab: AppTab = .home
    @State private var practiceIndex: Int = 0

    init() {
        NotificationScheduler.shared.registerCategoriesAndDelegate()
    }

    var body: some Scene {
        WindowGroup {
            Group {
                if store.state.isOnboarded {
                    MainTabView(selectedTab: $selectedTab, practiceIndex: $practiceIndex)
                } else {
                    OnboardingView()
                }
            }
            .environmentObject(store)
            .preferredColorScheme(.light)
            .onChange(of: scenePhase) { _, newPhase in
                if newPhase == .active {
                    // Sync updates written by Lock Screen WidgetKit AppIntents while app was backgrounded
                    store.reloadFromDisk()
                    if store.state.preferences.notificationsEnabled {
                        NotificationScheduler.shared.scheduleDailyProblemNotification(state: store.state)
                    }
                    if let pendingId = NotificationScheduler.shared.consumePendingProblemId() {
                        openPracticeForNotification(problemId: pendingId)
                    }
                }
            }
            .onAppear {
                if let pendingId = NotificationScheduler.shared.consumePendingProblemId() {
                    openPracticeForNotification(problemId: pendingId)
                }
            }
            .onReceive(NotificationCenter.default.publisher(for: NotificationScheduler.openProblemNotification)) { note in
                if let problemId = note.userInfo?["problemId"] as? String {
                    _ = NotificationScheduler.shared.consumePendingProblemId()
                    openPracticeForNotification(problemId: problemId)
                }
            }
            .onOpenURL { url in
                handleDeepLink(url)
            }
        }
    }

    private func openPracticeForNotification(problemId: String) {
        practiceIndex = store.indexOfProblem(withId: problemId) ?? store.state.currentProblemIndex
        selectedTab = .practice
    }

    /// Deep-link routing (e.g., `lemma://practice?index=2`, `lemma://mistakes`, `lemma://settings`).
    private func handleDeepLink(_ url: URL) {
        guard url.scheme == "lemma" else { return }
        switch url.host {
        case "practice":
            if let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
               let indexStr = components.queryItems?.first(where: { $0.name == "index" })?.value,
               let idx = Int(indexStr) {
                practiceIndex = idx
            } else {
                practiceIndex = store.state.currentProblemIndex
            }
            selectedTab = .practice
        case "mistakes":
            selectedTab = .mistakes
        case "settings":
            selectedTab = .settings
        default:
            selectedTab = .home
        }
    }
}
