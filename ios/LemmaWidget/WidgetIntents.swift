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
        let targetProblemId = problemId
        let chosenIndex = optionIndex
        await MainActor.run {
            let store = AppGroupStore.shared
            store.reloadFromDisk()

            let resolvedProblem = store.problem(withId: targetProblemId)
            if let problem = resolvedProblem,
               let options = problem.options,
               chosenIndex >= 0,
               chosenIndex < options.count {
                let isCorrect = (chosenIndex == problem.correctIndex)
                store.recordAnswer(
                    for: problem,
                    submittedAnswer: options[chosenIndex],
                    selectedOptionIndex: chosenIndex,
                    isCorrect: isCorrect,
                    advanceQueue: false
                )
            }
        }
        return .result()
    }
}

struct ToggleRevealIntent: AppIntent {
    static let title: LocalizedStringResource = "Reveal Solution"
    static let description = IntentDescription("Toggles answer and explanation visibility on the Lemma widget.")

    init() {}

    func perform() async throws -> some IntentResult {
        await MainActor.run {
            let store = AppGroupStore.shared
            store.reloadFromDisk()
            store.toggleWidgetSolutionReveal()
        }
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
        let textOnly = lockScreenOnly
        await MainActor.run {
            let store = AppGroupStore.shared
            store.reloadFromDisk()
            store.advanceProblem(lockScreenOnly: textOnly)
        }
        return .result()
    }
}

struct ResumeWidgetIntent: AppIntent {
    static let title: LocalizedStringResource = "Resume Lemma Widget"
    static let description = IntentDescription("Re-enables displaying math problems on the Lock Screen.")

    init() {}

    func perform() async throws -> some IntentResult {
        await MainActor.run {
            let store = AppGroupStore.shared
            store.reloadFromDisk()
            store.setLockscreenEnabled(true)
        }
        return .result()
    }
}
