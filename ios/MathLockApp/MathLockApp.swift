// MathLockApp.swift
// Main SwiftUI App Entry Point for Math Lock iOS

import SwiftUI

@main
struct MathLockApp: App {
    @StateObject private var appGroupManager = AppGroupManager.shared

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(appGroupManager)
        }
    }
}

struct ContentView: View {
    @EnvironmentObject var appGroupManager: AppGroupManager
    @State private var selectedLevel = "highschool"
    @State private var refreshCadenceHours = 12

    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Curriculum Track")) {
                    Picker("Education Level", selection: $selectedLevel) {
                        Text("Foundations & Drills").tag("foundations")
                        Text("High School & Exams (SAT/IB/AP)").tag("highschool")
                        Text("University Courses").tag("university")
                    }
                    .onChange(of: selectedLevel) { newLevel in
                        appGroupManager.updatePreferences(level: newLevel, hours: refreshCadenceHours)
                    }
                }

                Section(header: Text("Lock Screen Refresh Rate")) {
                    Picker("Cadence", selection: $refreshCadenceHours) {
                        Text("3 Hours (Intensive)").tag(3)
                        Text("6 Hours").tag(6)
                        Text("12 Hours (Default)").tag(12)
                        Text("24 Hours (Daily)").tag(24)
                    }
                    .pickerStyle(SegmentedPickerStyle())
                    .onChange(of: refreshCadenceHours) { newHours in
                        appGroupManager.updatePreferences(level: selectedLevel, hours: newHours)
                    }
                }

                Section(header: Text("Widget Status")) {
                    HStack {
                        Text("App Group Container")
                        Spacer()
                        Text("group.com.mathlock.app")
                            .font(.caption)
                            .foregroundColor(.gray)
                    }
                    HStack {
                        Text("Current Lockscreen Queue")
                        Spacer()
                        Text("\(appGroupManager.problemQueue.count) items")
                            .bold()
                    }
                }
            }
            .navigationTitle("Math Lock Settings")
        }
    }
}
