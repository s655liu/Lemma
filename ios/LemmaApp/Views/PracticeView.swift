// PracticeView.swift
// Focused Chalk & Ledger practice worksheet with MCQ, open-ended equivalence checking, auto-saved draft, and vector diagrams.

import SwiftUI
import UIKit

struct PracticeView: View {
    @EnvironmentObject private var store: AppGroupStore
    @Binding var practiceIndex: Int
    let scrollToTopToken: Int

    @AppStorage("practice_draft_answer") private var typedAnswer: String = ""
    @State private var selectedOption: Int? = nil
    @State private var isRevealed: Bool = false
    @State private var feedback: Bool? = nil // true = correct, false = incorrect
    @State private var advanceTask: Task<Void, Never>?

    private var queue: [MathProblem] { store.state.queue }

    private var normalizedIndex: Int {
        guard !queue.isEmpty else { return 0 }
        return ((practiceIndex % queue.count) + queue.count) % queue.count
    }

    private var currentProblem: MathProblem? {
        guard !queue.isEmpty else { return nil }
        return queue[normalizedIndex]
    }

    var body: some View {
        NavigationStack {
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        Color.clear.frame(height: 1).id("practice-top")

                        if let problem = currentProblem {
                            // Top Track & Stepper Bar
                            HStack {
                                Text(problem.category)
                                    .font(ChalkFont.body(12, weight: .semibold))
                                    .foregroundStyle(ChalkPalette.accentInk)
                                    .padding(.horizontal, 9)
                                    .padding(.vertical, 5)
                                    .background(ChalkPalette.accentSoft)
                                    .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))

                                Spacer()

                                HStack(spacing: 10) {
                                    Button {
                                        stepProblem(by: -1)
                                    } label: {
                                        Image(systemName: "arrow.left")
                                            .font(.system(size: 13, weight: .semibold))
                                            .frame(width: 32, height: 32)
                                            .background(ChalkPalette.surfaceElevated)
                                            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                                    .stroke(ChalkPalette.borderSubtle, lineWidth: 1)
                                            )
                                    }
                                    .buttonStyle(.plain)
                                    .accessibilityLabel("Previous problem")

                                    Text(String(format: "%02d / %02d", normalizedIndex + 1, max(1, queue.count)))
                                        .font(ChalkFont.mono(13, weight: .semibold))
                                        .monospacedDigit()
                                        .foregroundStyle(ChalkPalette.inkSecondary)

                                    Button {
                                        stepProblem(by: 1)
                                    } label: {
                                        Image(systemName: "arrow.right")
                                            .font(.system(size: 13, weight: .semibold))
                                            .frame(width: 32, height: 32)
                                            .background(ChalkPalette.surfaceElevated)
                                            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                                    .stroke(ChalkPalette.borderSubtle, lineWidth: 1)
                                            )
                                    }
                                    .buttonStyle(.plain)
                                    .accessibilityLabel("Next problem")
                                }
                            }

                            // Worksheet Card
                            VStack(alignment: .leading, spacing: 18) {
                                HStack(spacing: 8) {
                                    Text(problem.subject)
                                        .font(ChalkFont.body(13, weight: .medium))
                                        .foregroundStyle(ChalkPalette.inkSecondary)
                                    if let diffLabel = problem.difficultyLabel {
                                        Text(diffLabel)
                                            .font(ChalkFont.mono(11, weight: .semibold))
                                            .foregroundStyle(ChalkPalette.inkMuted)
                                            .padding(.horizontal, 7)
                                            .padding(.vertical, 2)
                                            .background(ChalkPalette.surfaceRecessed)
                                            .clipShape(RoundedRectangle(cornerRadius: 4, style: .continuous))
                                    }
                                }

                                MathRichText(text: problem.prompt, size: 19, weight: .semibold)
                                    .foregroundStyle(ChalkPalette.inkPrimary)
                                    .fixedSize(horizontal: false, vertical: true)

                                if let diagramSpec = problem.resolvedDiagramSpec {
                                    DiagramCanvasView(
                                        spec: diagramSpec,
                                        inkColor: ChalkPalette.inkPrimary,
                                        mutedColor: ChalkPalette.inkSecondary,
                                        showGrid: true,
                                        height: 136
                                    )
                                    .background(ChalkPalette.surfaceCanvas)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                                            .stroke(ChalkPalette.borderSubtle, lineWidth: 1)
                                    )
                                }

                                if problem.isMultipleChoice, let options = problem.options {
                                    multipleChoiceGrid(problem: problem, options: options)
                                } else {
                                    openEndedInput(problem: problem)
                                }

                                Divider().overlay(ChalkPalette.borderSubtle)

                                Button {
                                    withAnimation(.easeOut(duration: 0.16)) {
                                        isRevealed.toggle()
                                    }
                                } label: {
                                    Label(
                                        isRevealed ? "Hide solution" : "Reveal solution",
                                        systemImage: isRevealed ? "eye.slash" : "eye"
                                    )
                                    .font(ChalkFont.body(14, weight: .semibold))
                                    .foregroundStyle(ChalkPalette.inkSecondary)
                                }
                                .buttonStyle(.plain)

                                if isRevealed {
                                    VStack(alignment: .leading, spacing: 6) {
                                        HStack(spacing: 8) {
                                            Text("Answer")
                                                .font(ChalkFont.body(12, weight: .bold))
                                                .foregroundStyle(ChalkPalette.inkSecondary)
                                            MathRichText(
                                                text: problem.correctAnswer,
                                                size: 15,
                                                weight: .semibold,
                                                design: .monospaced
                                            )
                                            .foregroundStyle(ChalkPalette.inkPrimary)
                                        }
                                        MathRichText(text: problem.explanation, size: 14, weight: .regular)
                                            .foregroundStyle(ChalkPalette.inkSecondary)
                                            .fixedSize(horizontal: false, vertical: true)
                                    }
                                    .padding(14)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .background(ChalkPalette.surfaceCanvas)
                                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                                            .stroke(ChalkPalette.borderSubtle, lineWidth: 1)
                                    )
                                }

                                if let feedback {
                                    HStack(spacing: 8) {
                                        Image(systemName: feedback ? "checkmark.circle.fill" : "xmark.circle.fill")
                                        Text(
                                            feedback
                                                ? "Correct. Streak +1 — loading next problem."
                                                : "Logged to Mistake Bank — loading next problem."
                                        )
                                        .font(ChalkFont.body(13, weight: .semibold))
                                    }
                                    .foregroundStyle(feedback ? ChalkPalette.stateCorrect : ChalkPalette.stateIncorrect)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 10)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .background(feedback ? ChalkPalette.stateCorrectBg : ChalkPalette.stateIncorrectBg)
                                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                                }
                            }
                            .chalkCard(padding: 20)
                        }
                    }
                    .padding(.horizontal, 18)
                    .padding(.vertical, 16)
                    .frame(maxWidth: 720)
                    .frame(maxWidth: .infinity)
                }
                .background(ChalkPalette.surfaceCanvas)
                .onChange(of: scrollToTopToken) { _, _ in
                    withAnimation(.easeOut(duration: 0.25)) {
                        proxy.scrollTo("practice-top", anchor: .top)
                    }
                }
                .onChange(of: currentProblem?.id) { _, _ in
                    resetWorksheetState()
                }
                .onDisappear {
                    advanceTask?.cancel()
                }
            }
            .navigationTitle("Practice")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private func multipleChoiceGrid(problem: MathProblem, options: [String]) -> some View {
        let letters = ["A", "B", "C", "D"]
        return LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
            ForEach(Array(options.enumerated()), id: \.offset) { idx, option in
                let isPicked = selectedOption == idx
                let isCorrectChoice = idx == problem.correctIndex
                let bg: Color = {
                    guard let feedback else { return ChalkPalette.surfaceCanvas }
                    if isPicked && feedback { return ChalkPalette.stateCorrectBg }
                    if isPicked && !feedback { return ChalkPalette.stateIncorrectBg }
                    return ChalkPalette.surfaceCanvas
                }()
                let border: Color = {
                    guard let feedback else { return ChalkPalette.borderSubtle }
                    if isPicked && feedback { return ChalkPalette.stateCorrect }
                    if isPicked && !feedback { return ChalkPalette.stateIncorrect }
                    if !feedback && isCorrectChoice { return ChalkPalette.stateCorrect }
                    return ChalkPalette.borderSubtle
                }()

                Button {
                    submitMultipleChoice(problem: problem, option: option, idx: idx)
                } label: {
                    HStack(spacing: 10) {
                        Text(idx < letters.count ? letters[idx] : "\(idx + 1)")
                            .font(ChalkFont.mono(12, weight: .semibold))
                            .foregroundStyle(ChalkPalette.inkSecondary)
                            .frame(width: 24, height: 24)
                            .background(ChalkPalette.surfaceElevated)
                            .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 6, style: .continuous)
                                    .stroke(ChalkPalette.borderSubtle, lineWidth: 1)
                            )
                        MathRichText(text: option, size: 14, weight: .medium)
                            .foregroundStyle(ChalkPalette.inkPrimary)
                            .multilineTextAlignment(.leading)
                        Spacer(minLength: 0)
                    }
                    .padding(12)
                    .background(bg)
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .stroke(border, lineWidth: border == ChalkPalette.borderSubtle ? 1 : 1.5)
                    )
                }
                .buttonStyle(.plain)
                .disabled(feedback != nil)
            }
        }
    }

    private func openEndedInput(problem: MathProblem) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                TextField("Answer (e.g. 1/3, ln(2), 4)", text: $typedAnswer)
                    .font(ChalkFont.mono(15))
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .disabled(feedback != nil)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 11)
                    .background(ChalkPalette.surfaceCanvas)
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .stroke(ChalkPalette.borderStrong, lineWidth: 1)
                    )
                    .onSubmit {
                        submitTypedAnswer(problem: problem)
                    }

                Button("Check") {
                    submitTypedAnswer(problem: problem)
                }
                .buttonStyle(ChalkPrimaryButtonStyle())
                .disabled(typedAnswer.trimmingCharacters(in: .whitespaces).isEmpty || feedback != nil)
            }

            if isRevealed && feedback == nil {
                HStack(spacing: 10) {
                    Button {
                        recordResult(problem: problem, submitted: problem.correctAnswer, isCorrect: true)
                    } label: {
                        Label("Got it right", systemImage: "checkmark")
                            .font(ChalkFont.body(13, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(ChalkPalette.stateCorrect)
                            .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                    }
                    .buttonStyle(.plain)

                    Button {
                        recordResult(problem: problem, submitted: "Marked for review", isCorrect: false)
                    } label: {
                        Label("Log mistake", systemImage: "xmark")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(ChalkSecondaryButtonStyle())
                }
            }
        }
    }

    private func submitMultipleChoice(problem: MathProblem, option: String, idx: Int) {
        guard selectedOption == nil, feedback == nil else { return }
        selectedOption = idx
        let isCorrect = idx == problem.correctIndex
        recordResult(problem: problem, submitted: option, selectedIndex: idx, isCorrect: isCorrect)
    }

    private func submitTypedAnswer(problem: MathProblem) {
        let trimmed = typedAnswer.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, feedback == nil else { return }
        let isCorrect = MathEvaluator.isEquivalent(
            userInput: trimmed,
            correctAnswer: problem.correctAnswer,
            acceptableAnswers: problem.acceptableAnswers ?? []
        )
        recordResult(problem: problem, submitted: trimmed, isCorrect: isCorrect)
    }

    private func recordResult(
        problem: MathProblem,
        submitted: String,
        selectedIndex: Int? = nil,
        isCorrect: Bool
    ) {
        advanceTask?.cancel()
        feedback = isCorrect
        isRevealed = true

        UINotificationFeedbackGenerator().notificationOccurred(isCorrect ? .success : .error)
        store.recordAnswer(
            for: problem,
            submittedAnswer: submitted,
            selectedOptionIndex: selectedIndex,
            isCorrect: isCorrect,
            advanceQueue: false
        )

        advanceTask = Task {
            try? await Task.sleep(for: .seconds(isCorrect ? 1.5 : 2.2))
            guard !Task.isCancelled else { return }
            await MainActor.run {
                stepProblem(by: 1)
            }
        }
    }

    private func resetWorksheetState() {
        advanceTask?.cancel()
        selectedOption = nil
        typedAnswer = ""
        isRevealed = false
        feedback = nil
    }

    private func stepProblem(by delta: Int) {
        guard !queue.isEmpty else { return }
        let nextIndex = ((practiceIndex + delta) % queue.count + queue.count) % queue.count
        if nextIndex == practiceIndex {
            resetWorksheetState()
        } else {
            practiceIndex = nextIndex
        }
    }
}
