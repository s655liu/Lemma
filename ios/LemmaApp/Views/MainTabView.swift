// MainTabView.swift
// 4-tab native iOS bar (Home far-left, Settings far-right; tapping active tab scrolls to top).

import SwiftUI

enum AppTab: Hashable {
    case home
    case practice
    case mistakes
    case settings
}

struct MainTabView: View {
    @EnvironmentObject private var store: AppGroupStore
    @Binding var selectedTab: AppTab
    @Binding var practiceIndex: Int

    @State private var scrollToTopToken: Int = 0

    var body: some View {
        TabView(selection: tabSelectionBinding) {
            HomeDashboardView(
                scrollToTopToken: scrollToTopToken,
                onOpenPractice: { idx in
                    practiceIndex = idx
                    selectedTab = .practice
                }
            )
            .tabItem {
                Label("Home", systemImage: "house")
            }
            .tag(AppTab.home)

            PracticeView(
                practiceIndex: $practiceIndex,
                scrollToTopToken: scrollToTopToken
            )
            .tabItem {
                Label("Practice", systemImage: "pencil.line")
            }
            .tag(AppTab.practice)

            MistakeBankView(
                scrollToTopToken: scrollToTopToken,
                onGoToPractice: {
                    selectedTab = .practice
                }
            )
            .tabItem {
                Label("Mistakes", systemImage: "book.closed")
            }
            .badge(store.state.mistakeBank.count)
            .tag(AppTab.mistakes)

            SettingsView(scrollToTopToken: scrollToTopToken)
                .tabItem {
                    Label("Settings", systemImage: "slider.horizontal.3")
                }
                .tag(AppTab.settings)
        }
        .tint(ChalkPalette.accent)
    }

    private var tabSelectionBinding: Binding<AppTab> {
        Binding(
            get: { selectedTab },
            set: { newTab in
                if newTab == selectedTab {
                    // Jakob's Law #4: Tapping the active tab smoothly scrolls back to the top.
                    scrollToTopToken += 1
                } else {
                    selectedTab = newTab
                }
            }
        )
    }
}
