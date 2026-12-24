// AppGroupStore.swift
// Shared App Group container (`group.com.lemma.app`) used by both LemmaApp and LemmaWidget.

import Foundation
import Combine
import WidgetKit

final class AppGroupStore: ObservableObject {
    static let shared = AppGroupStore()
    static let appGroupID = "group.com.lemma.app"
    private static let stateStorageKey = "lemma_state_v1"

    @Published private(set) var state: LemmaState

    private var defaults: UserDefaults {
        UserDefaults(suiteName: Self.appGroupID) ?? .standard
    }

    private init() {
        self.state = Self.loadFromDefaults(UserDefaults(suiteName: Self.appGroupID) ?? .standard)
    }

    // MARK: - Persistence

    static func loadCurrentState() -> LemmaState {
        let storeDefaults = UserDefaults(suiteName: Self.appGroupID) ?? .standard
        return loadFromDefaults(storeDefaults)
    }

    func reloadFromDisk() {
        let fresh = Self.loadFromDefaults(defaults)
        if Thread.isMainThread {
            self.state = fresh
        } else {
            DispatchQueue.main.async {
                self.state = fresh
            }
        }
    }

    private static func loadFromDefaults(_ defaults: UserDefaults) -> LemmaState {
        if let data = defaults.data(forKey: stateStorageKey),
           var decoded = try? JSONDecoder().decode(LemmaState.self, from: data) {
            if decoded.preferences.category == "IB Math" {
                decoded.preferences.category = "IB Math (AA/AI)"
            }
            if decoded.queue.isEmpty {
                decoded.queue = ProblemRepository.generateQueue(
                    level: decoded.preferences.level,
                    category: decoded.preferences.category,
                    subjects: decoded.preferences.subjects,
                    count: 10
                )
            }
            return decoded
        }

        var initial = LemmaState()
        initial.queue = ProblemRepository.generateQueue(
            level: initial.preferences.level,
            category: initial.preferences.category,
            subjects: initial.preferences.subjects,
            count: 10
        )
        return initial
    }

    private func save(_ newState: LemmaState, reloadWidgets: Bool = true) {
        self.state = newState
        if let encoded = try? JSONEncoder().encode(newState) {
            defaults.set(encoded, forKey: Self.stateStorageKey)
        }
        if reloadWidgets {
            WidgetCenter.shared.reloadAllTimelines()
        }
    }

    // MARK: - Onboarding & Preferences

    func completeOnboarding(
        level: EducationLevel,
        category: String,
        subjects: [String],
        refreshHours: Int
    ) {
        var next = state
        next.isOnboarded = true
        next.preferences.level = level
        next.preferences.category = category
        next.preferences.subjects = subjects
        next.preferences.refreshIntervalHours = refreshHours
        next.preferences.lockscreenEnabled = true
        next.queue = ProblemRepository.generateQueue(
            level: level,
            category: category,
            subjects: subjects,
            count: 10
        )
        next.currentProblemIndex = 0
        next.widgetSolutionRevealed = false
        next.lastWidgetFeedback = nil
        next.lastRefreshDate = Date()
        save(next)
    }

    func restartOnboarding() {
        var next = state
        next.isOnboarded = false
        save(next, reloadWidgets: false)
    }

    func setLockscreenEnabled(_ enabled: Bool) {
        var next = state
        next.preferences.lockscreenEnabled = enabled
        save(next)
    }

    func setNotificationsEnabled(_ enabled: Bool) {
        var next = state
        next.preferences.notificationsEnabled = enabled
        save(next, reloadWidgets: false)
    }

    func setQuietHoursEnabled(_ enabled: Bool) {
        var next = state
        next.preferences.quietHoursEnabled = enabled
        save(next)
    }

    func setRefreshInterval(hours: Int) {
        var next = state
        next.preferences.refreshIntervalHours = hours
        save(next)
    }

    func setLevel(_ level: EducationLevel) {
        let defaultCat = level.categories.first ?? "SAT/ACT Prep"
        let defaultSubjects = EducationLevel.subjects(for: defaultCat)
        var next = state
        next.preferences.level = level
        next.preferences.category = defaultCat
        next.preferences.subjects = defaultSubjects
        next.queue = ProblemRepository.generateQueue(
            level: level,
            category: defaultCat,
            subjects: defaultSubjects,
            count: 10
        )
        next.currentProblemIndex = 0
        next.widgetSolutionRevealed = false
        next.lastWidgetFeedback = nil
        next.lastRefreshDate = Date()
        save(next)
    }

    func setCategory(_ category: String) {
        let defaultSubjects = EducationLevel.subjects(for: category)
        var next = state
        next.preferences.category = category
        next.preferences.subjects = defaultSubjects
        next.queue = ProblemRepository.generateQueue(
            level: next.preferences.level,
            category: category,
            subjects: defaultSubjects,
            count: 10
        )
        next.currentProblemIndex = 0
        next.widgetSolutionRevealed = false
        next.lastWidgetFeedback = nil
        next.lastRefreshDate = Date()
        save(next)
    }

    func toggleSubject(_ subject: String) {
        var next = state
        let validSubjects = EducationLevel.subjects(for: next.preferences.category)
        var current = next.preferences.subjects.filter { validSubjects.contains($0) }
        if current.isEmpty {
            current = validSubjects
        }
        if let existingIdx = current.firstIndex(of: subject) {
            guard current.count > 1 else { return }
            current.remove(at: existingIdx)
        } else {
            current.append(subject)
        }
        next.preferences.subjects = current
        next.queue = ProblemRepository.generateQueue(
            level: next.preferences.level,
            category: next.preferences.category,
            subjects: current,
            count: 10
        )
        next.currentProblemIndex = 0
        next.widgetSolutionRevealed = false
        next.lastWidgetFeedback = nil
        next.lastRefreshDate = Date()
        save(next)
    }

    func refreshQueue() {
        var next = state
        next.queue = ProblemRepository.generateQueue(
            level: next.preferences.level,
            category: next.preferences.category,
            subjects: next.preferences.subjects,
            count: 10
        )
        next.currentProblemIndex = 0
        next.widgetSolutionRevealed = false
        next.lastWidgetFeedback = nil
        next.lastRefreshDate = Date()
        save(next)
    }

    // MARK: - Problem Progression & Answer Evaluation

    func selectProblem(at index: Int) {
        guard !state.queue.isEmpty else { return }
        var next = state
        next.currentProblemIndex = ((index % next.queue.count) + next.queue.count) % next.queue.count
        next.widgetSolutionRevealed = false
        next.lastWidgetFeedback = nil
        save(next)
    }

    func advanceProblem(fromProblemId: String? = nil, lockScreenOnly: Bool = false) {
        guard !state.queue.isEmpty else { return }
        var next = state
        let count = next.queue.count
        let baseIndex: Int
        if let fromId = fromProblemId, !fromId.isEmpty,
           let matchedIdx = next.queue.firstIndex(where: { $0.id == fromId }) {
            baseIndex = matchedIdx
        } else {
            baseIndex = next.currentProblemIndex
        }

        var candidate = (baseIndex + 1) % count
        if lockScreenOnly {
            // Skip diagram-heavy problems when advancing from the compact Lock Screen widget
            for step in 1...count {
                let idx = (baseIndex + step) % count
                if !next.queue[idx].hasVisualDiagram {
                    candidate = idx
                    break
                }
            }
        }
        next.currentProblemIndex = candidate
        next.widgetSolutionRevealed = false
        next.lastWidgetFeedback = nil
        save(next)
    }

    /// Returns the problem matching `id` in the queue, or falls back to `currentProblem`.
    func problem(withId id: String) -> MathProblem? {
        state.queue.first(where: { $0.id == id }) ?? state.currentProblem
    }

    /// Returns the queue index matching `id`, or `nil` if not currently in the queue.
    func indexOfProblem(withId id: String) -> Int? {
        state.queue.firstIndex(where: { $0.id == id })
    }

    /// Returns the first glanceable text-only problem from `currentProblemIndex` onward for compact Lock Screen widgets.
    static func lockScreenProblem(in state: LemmaState) -> (problem: MathProblem, index: Int)? {
        guard !state.queue.isEmpty else { return nil }
        let count = state.queue.count
        for offset in 0..<count {
            let idx = (state.currentProblemIndex + offset) % count
            if !state.queue[idx].hasVisualDiagram {
                return (state.queue[idx], idx)
            }
        }
        let fallbackIdx = max(0, min(state.currentProblemIndex, count - 1))
        return (state.queue[fallbackIdx], fallbackIdx)
    }

    func toggleWidgetSolutionReveal(forProblemId problemId: String? = nil) {
        var next = state
        if let targetId = problemId, !targetId.isEmpty,
           let matchedIdx = next.queue.firstIndex(where: { $0.id == targetId }),
           matchedIdx != next.currentProblemIndex {
            // Sync to the scheduled timeline slot the user tapped and reveal its solution
            next.currentProblemIndex = matchedIdx
            next.widgetSolutionRevealed = true
            next.lastWidgetFeedback = nil
        } else {
            next.widgetSolutionRevealed.toggle()
        }
        save(next)
    }

    @discardableResult
    func recordAnswer(
        for problem: MathProblem,
        submittedAnswer: String,
        selectedOptionIndex: Int? = nil,
        isCorrect: Bool,
        advanceQueue: Bool = false,
        syncCurrentIndex: Bool = false
    ) -> Bool {
        var next = state

        if syncCurrentIndex,
           let matchedIdx = next.queue.firstIndex(where: { $0.id == problem.id }) {
            next.currentProblemIndex = matchedIdx
        }

        if isCorrect {
            next.streak += 1
            next.solvedCount += 1
        } else {
            next.streak = 0
            if !next.mistakeBank.contains(where: { $0.id == problem.id }) {
                next.mistakeBank.insert(
                    MistakeEntry(
                        id: problem.id,
                        prompt: problem.prompt,
                        userAnswer: submittedAnswer,
                        correctAnswer: problem.correctAnswer,
                        explanation: problem.explanation,
                        category: problem.category,
                        level: problem.level,
                        loggedAt: Date()
                    ),
                    at: 0
                )
            }
        }

        next.lastWidgetFeedback = WidgetFeedbackState(
            problemId: problem.id,
            selectedIndex: selectedOptionIndex,
            isCorrect: isCorrect,
            timestamp: Date()
        )
        next.widgetSolutionRevealed = true

        if advanceQueue && !next.queue.isEmpty {
            next.currentProblemIndex = (next.currentProblemIndex + 1) % next.queue.count
            next.widgetSolutionRevealed = false
            next.lastWidgetFeedback = nil
        }

        save(next)
        return isCorrect
    }

    // MARK: - Mistake Bank

    func markMistakeMastered(id: String) {
        var next = state
        next.mistakeBank.removeAll { $0.id == id }
        save(next, reloadWidgets: false)
    }

    func clearAllMistakes() {
        var next = state
        next.mistakeBank.removeAll()
        save(next, reloadWidgets: false)
    }

    // MARK: - Quiet Hours Check (22:00 – 07:00)

    static func isWithinQuietHours(date: Date = Date(), preferences: UserPreferences) -> Bool {
        guard preferences.quietHoursEnabled else { return false }
        let hour = Calendar.current.component(.hour, from: date)
        return hour >= 22 || hour < 7
    }
}
