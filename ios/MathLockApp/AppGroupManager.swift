// AppGroupManager.swift
// Shared App Group Container Manager for WidgetKit

import Foundation
import Combine

struct MathProblemItem: Codable, Identifiable {
    let id: String
    let prompt: String
    let options: [String]
    let correctIndex: Int
    let category: String
    let explanation: String
}

final class AppGroupManager: ObservableObject {
    static let shared = AppGroupManager()
    static let appGroupID = "group.com.mathlock.app"

    @Published var problemQueue: [MathProblemItem] = []

    private var sharedDefaults: UserDefaults? {
        UserDefaults(suiteName: AppGroupManager.appGroupID)
    }

    private init() {
        loadQueue()
    }

    func updatePreferences(level: String, hours: Int) {
        sharedDefaults?.set(level, forKey: "user_level")
        sharedDefaults?.set(hours, forKey: "refresh_hours")
        generateAndSyncQueue(level: level)
    }

    func generateAndSyncQueue(level: String) {
        // Pre-compute 48-hour queue for WidgetKit TimelineProvider
        let sampleItems: [MathProblemItem] = [
            MathProblemItem(id: "1", prompt: "If 3x + 7 = 22, x = ?", options: ["3", "4", "5", "6"], correctIndex: 2, category: "SAT Math", explanation: "3x = 15 => x = 5"),
            MathProblemItem(id: "2", prompt: "d/dx [ 4x^3 ] = ?", options: ["12x^2", "4x^2", "12x^3", "16x^2"], correctIndex: 0, category: "AP Calculus", explanation: "Power rule 4*3*x^2 = 12x^2"),
            MathProblemItem(id: "3", prompt: "det |3 2; 1 4| = ?", options: ["10", "14", "8", "12"], correctIndex: 0, category: "Linear Algebra", explanation: "3*4 - 2*1 = 10")
        ]

        if let encoded = try? JSONEncoder().encode(sampleItems) {
            sharedDefaults?.set(encoded, forKey: "problem_queue")
        }
        self.problemQueue = sampleItems
    }

    func loadQueue() {
        if let data = sharedDefaults?.data(forKey: "problem_queue"),
           let items = try? JSONDecoder().decode([MathProblemItem].self, from: data) {
            self.problemQueue = items
        } else {
            generateAndSyncQueue(level: "highschool")
        }
    }
}
