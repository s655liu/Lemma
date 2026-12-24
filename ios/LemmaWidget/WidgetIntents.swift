// WidgetIntents.swift
// iOS 17+ Interactive AppIntents for Lock Screen and Home Screen widgets.

import AppIntents
import WidgetKit

struct SelectOptionIntent: AppIntent {
    static let title: LocalizedStringResource = "Select Math Option"
    static let description = IntentDescription("Evaluates the tapped multiple-choice option on the Lemma widget.")

    @Parameter(title: "Problem ID")
    var problemId: String

    @Parameter(title: "Option Index")
    var optionIndex: Int

    init() {
        self.problemId = ""
        self.optionIndex = 0
    }

    init(problemId: String, optionIndex: Int) {
        self.problemId = problemId
        self.optionIndex = optionIndex
    }

    func perform() async throws -> some IntentResult {
        let store = AppGroupStore.shared
        store.reloadFromDisk()
        let currentState = AppGroupStore.loadCurrentState()

        let resolvedProblem = currentState.queue.first(where: { $0.id == problemId }) ?? currentState.currentProblem
        if let problem = resolvedProblem,
           let options = problem.options,
           optionIndex >= 0,
           optionIndex < options.count {
            let isCorrect = (optionIndex == problem.correctIndex)
            store.recordAnswer(
                for: problem,
                submittedAnswer: options[optionIndex],
                selectedOptionIndex: optionIndex,
                isCorrect: isCorrect,
                advanceQueue: false
            )
        }
        return .result()
    }
}

struct ToggleRevealIntent: AppIntent {
    static let title: LocalizedStringResource = "Reveal Solution"
    static let description = IntentDescription("Toggles answer and explanation visibility on the Lemma widget.")

    init() {}

    func perform() async throws -> some IntentResult {
        let store = AppGroupStore.shared
        store.reloadFromDisk()
        store.toggleWidgetSolutionReveal()
        return .result()
    }
}

struct NextProblemIntent: AppIntent {
    static let title: LocalizedStringResource = "Next Math Problem"
    static let description = IntentDescription("Advances the Lemma widget to the next queued problem.")

    @Parameter(title: "Lock Screen Text-Only")
    var lockScreenOnly: Bool

    init() {
        self.lockScreenOnly = false
    }

    init(lockScreenOnly: Bool) {
        self.lockScreenOnly = lockScreenOnly
    }

    func perform() async throws -> some IntentResult {
        let store = AppGroupStore.shared
        store.reloadFromDisk()
        store.advanceProblem(lockScreenOnly: lockScreenOnly)
        return .result()
    }
}

struct ResumeWidgetIntent: AppIntent {
    static let title: LocalizedStringResource = "Resume Lemma Widget"
    static let description = IntentDescription("Re-enables displaying math problems on the Lock Screen.")

    init() {}

    func perform() async throws -> some IntentResult {
        let store = AppGroupStore.shared
        store.reloadFromDisk()
        store.setLockscreenEnabled(true)
        return .result()
    }
}
