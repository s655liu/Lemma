// LemmaWidget.swift
// Native iOS 17+ WidgetKit extension supporting:
// - Lock Screen (.accessoryRectangular, .accessoryInline): automatically filtered to glanceable text-only problems
// - Home Screen (.systemSmall, .systemMedium, .systemLarge): full diagram + interactive option rendering with zero expand friction

import WidgetKit
import SwiftUI
import AppIntents

struct LemmaEntry: TimelineEntry {
    let date: Date
    let problem: MathProblem
    let problemIndex: Int
    let isLockscreenEnabled: Bool
    let isQuietHours: Bool
    let isSolutionRevealed: Bool
    let feedback: WidgetFeedbackState?
    let streak: Int
}

struct LemmaTimelineProvider: TimelineProvider {
    private static var sampleProblem: MathProblem {
        MathProblem(
            id: "placeholder_sat",
            level: "highschool",
            category: "SAT/ACT Prep",
            subject: "Heart of Algebra",
            prompt: "If 3x + 7 = 22, what is 2x - 3?",
            shortPrompt: "3x + 7 = 22, 2x - 3 = ?",
            options: ["5", "7", "9", "11"],
            correctIndex: 1,
            correctAnswer: "7",
            acceptableAnswers: ["7"],
            explanation: "3x = 15 ⟹ x = 5. 2(5) - 3 = 7.",
            hasDiagram: false,
            diagramSvg: nil,
            diagram: nil
        )
    }

    private func isCompactLockScreenFamily(_ family: WidgetFamily) -> Bool {
        family == .accessoryRectangular || family == .accessoryInline
    }

    func placeholder(in context: Context) -> LemmaEntry {
        LemmaEntry(
            date: Date(),
            problem: Self.sampleProblem,
            problemIndex: 0,
            isLockscreenEnabled: true,
            isQuietHours: false,
            isSolutionRevealed: false,
            feedback: nil,
            streak: 3
        )
    }

    func getSnapshot(in context: Context, completion: @escaping (LemmaEntry) -> Void) {
        let state = AppGroupStore.loadCurrentState()
        let now = Date()

        let picked: (problem: MathProblem, index: Int)
        if isCompactLockScreenFamily(context.family),
           let ls = AppGroupStore.lockScreenProblem(in: state) {
            picked = ls
        } else {
            picked = (state.currentProblem ?? Self.sampleProblem, state.currentProblemIndex)
        }

        let entry = LemmaEntry(
            date: now,
            problem: picked.problem,
            problemIndex: picked.index,
            isLockscreenEnabled: state.preferences.lockscreenEnabled,
            isQuietHours: AppGroupStore.isWithinQuietHours(date: now, preferences: state.preferences),
            isSolutionRevealed: state.widgetSolutionRevealed,
            feedback: state.lastWidgetFeedback?.problemId == picked.problem.id ? state.lastWidgetFeedback : nil,
            streak: state.streak
        )
        completion(entry)
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<LemmaEntry>) -> Void) {
        let state = AppGroupStore.loadCurrentState()
        let now = Date()
        let cadence = max(3, state.preferences.refreshIntervalHours)
        let compactLockScreen = isCompactLockScreenFamily(context.family)

        guard state.preferences.lockscreenEnabled else {
            let pausedEntry = LemmaEntry(
                date: now,
                problem: state.currentProblem ?? Self.sampleProblem,
                problemIndex: state.currentProblemIndex,
                isLockscreenEnabled: false,
                isQuietHours: false,
                isSolutionRevealed: false,
                feedback: nil,
                streak: state.streak
            )
            completion(Timeline(entries: [pausedEntry], policy: .never))
            return
        }

        let indexedQueue: [(problem: MathProblem, index: Int)]
        if state.queue.isEmpty {
            indexedQueue = [(Self.sampleProblem, 0)]
        } else {
            let rotated = (0..<state.queue.count).map { offset -> (MathProblem, Int) in
                let idx = (state.currentProblemIndex + offset) % state.queue.count
                return (state.queue[idx], idx)
            }
            if compactLockScreen {
                // Keep Lock Screen widgets strictly glanceable & text-only; diagram problems route to
                // Home Screen widgets (.systemMedium / .systemLarge) and expandable Rich Notifications.
                let textOnly = rotated.filter { !$0.0.hasVisualDiagram }
                indexedQueue = textOnly.isEmpty ? rotated : textOnly
            } else {
                indexedQueue = rotated
            }
        }

        var entries: [LemmaEntry] = []
        let slotCount = max(1, min(indexedQueue.count, 48 / cadence + 1))

        for step in 0..<slotCount {
            let entryDate = Calendar.current.date(byAdding: .hour, value: step * cadence, to: now) ?? now
            let slot = indexedQueue[step % indexedQueue.count]
            let isFirst = (step == 0)
            let matchingFeedback = (isFirst && state.lastWidgetFeedback?.problemId == slot.problem.id)
                ? state.lastWidgetFeedback
                : nil

            entries.append(
                LemmaEntry(
                    date: entryDate,
                    problem: slot.problem,
                    problemIndex: slot.index,
                    isLockscreenEnabled: true,
                    isQuietHours: AppGroupStore.isWithinQuietHours(date: entryDate, preferences: state.preferences),
                    isSolutionRevealed: isFirst ? state.widgetSolutionRevealed : false,
                    feedback: matchingFeedback,
                    streak: state.streak
                )
            )
        }

        completion(Timeline(entries: entries, policy: .atEnd))
    }
}

struct LemmaWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: LemmaEntry

    private var deepLinkURL: URL {
        URL(string: "lemma://practice?index=\(entry.problemIndex)") ?? URL(string: "lemma://home")!
    }

    var body: some View {
        Group {
            switch family {
            case .accessoryInline:
                inlineLockScreenView
            case .accessoryRectangular:
                rectangularLockScreenView
            case .systemSmall:
                smallHomeWidgetView
            case .systemMedium:
                mediumHomeWidgetView
            case .systemLarge:
                largeHomeWidgetView
            default:
                rectangularLockScreenView
            }
        }
        .widgetURL(deepLinkURL)
    }

    // MARK: - Lock Screen Inline (above clock, text-only)

    private var inlineLockScreenView: some View {
        Group {
            if !entry.isLockscreenEnabled {
                Label("Lemma Paused", systemImage: "pause.circle")
            } else if entry.isQuietHours {
                Label("Lemma · Quiet Hours", systemImage: "moon.fill")
            } else {
                MathRichText(
                    text: "∑ \(entry.problem.displayShortPrompt)",
                    size: 13,
                    weight: .medium,
                    allowStackedFractions: false
                )
            }
        }
    }

    // MARK: - Lock Screen Rectangular (iOS 17+ Interactive, glanceable text-only)

    private var rectangularLockScreenView: some View {
        VStack(alignment: .leading, spacing: 3) {
            if !entry.isLockscreenEnabled {
                HStack(spacing: 4) {
                    Image(systemName: "pause.circle")
                        .font(.caption2)
                    Text("Lemma Paused")
                        .font(.caption2.weight(.semibold))
                }
                Button(intent: ResumeWidgetIntent()) {
                    Text("Tap to Resume")
                        .font(.caption2.weight(.bold))
                }
                .buttonStyle(.plain)
            } else if entry.isQuietHours {
                HStack(spacing: 4) {
                    Image(systemName: "moon.fill")
                        .font(.caption2)
                    Text("Quiet Hours (22:00–07:00)")
                        .font(.caption2.weight(.semibold))
                }
                Text("Next problem surfaces at 07:00")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            } else {
                HStack(spacing: 4) {
                    Text("∑ \(entry.problem.category)")
                        .font(.system(size: 10, weight: .bold))
                        .lineLimit(1)
                    Spacer()
                    if let fb = entry.feedback {
                        Text(fb.isCorrect ? "Correct" : "Review")
                            .font(.system(size: 10, weight: .bold))
                    } else {
                        Button(intent: NextProblemIntent(lockScreenOnly: true, currentProblemId: entry.problem.id)) {
                            Image(systemName: "forward.end.fill")
                                .font(.system(size: 9))
                        }
                        .buttonStyle(.plain)
                    }
                }

                MathRichText(text: entry.problem.displayShortPrompt, size: 12, weight: .semibold)
                    .lineLimit(2)

                if entry.isSolutionRevealed {
                    HStack {
                        MathRichText(
                            text: "Ans: \(entry.problem.correctAnswer)",
                            size: 11,
                            weight: .bold,
                            design: .monospaced
                        )
                        .lineLimit(1)
                        Spacer()
                        Button(intent: NextProblemIntent(lockScreenOnly: true, currentProblemId: entry.problem.id)) {
                            Text("Next →")
                                .font(.system(size: 10, weight: .semibold))
                        }
                        .buttonStyle(.plain)
                    }
                } else if entry.problem.hasVisualDiagram {
                    // Graceful fallback only if every problem in the active track requires a diagram
                    HStack(spacing: 4) {
                        Image(systemName: "triangle")
                            .font(.system(size: 9, weight: .semibold))
                        Text("Figure problem · Tap to open")
                            .font(.system(size: 10, weight: .semibold))
                            .lineLimit(1)
                    }
                    .foregroundStyle(.secondary)
                } else if entry.problem.isMultipleChoice, let options = entry.problem.options {
                    HStack(spacing: 4) {
                        ForEach(Array(options.prefix(4).enumerated()), id: \.offset) { idx, opt in
                            Button(intent: SelectOptionIntent(problemId: entry.problem.id, optionIndex: idx)) {
                                MathRichText(text: opt, size: 10, weight: .semibold)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.75)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 2)
                                    .background(Color.primary.opacity(0.14))
                                    .clipShape(RoundedRectangle(cornerRadius: 4, style: .continuous))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                } else {
                    Button(intent: ToggleRevealIntent(problemId: entry.problem.id)) {
                        Text("Reveal Answer")
                            .font(.system(size: 10, weight: .semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 2)
                            .background(Color.primary.opacity(0.14))
                            .clipShape(RoundedRectangle(cornerRadius: 4, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .containerBackground(for: .widget) { Color.clear }
    }

    // MARK: - Home Screen Small (Chalk & Ledger OLED Card)

    private var smallHomeWidgetView: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("∑")
                    .font(ChalkFont.editorialTitle(14))
                    .foregroundStyle(ChalkPalette.oledScreen)
                    .frame(width: 20, height: 20)
                    .background(ChalkPalette.oledInk)
                    .clipShape(RoundedRectangle(cornerRadius: 5, style: .continuous))
                Spacer()
                Text("\(entry.streak)")
                    .font(ChalkFont.mono(11, weight: .semibold))
                    .foregroundStyle(ChalkPalette.accent)
            }

            if !entry.isLockscreenEnabled {
                Spacer()
                Text("Widget Paused")
                    .font(ChalkFont.body(13, weight: .semibold))
                    .foregroundStyle(ChalkPalette.oledInk)
                Button(intent: ResumeWidgetIntent()) {
                    Text("Resume")
                        .font(ChalkFont.body(12, weight: .semibold))
                        .foregroundStyle(ChalkPalette.oledScreen)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                        .background(ChalkPalette.oledInk)
                        .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                }
                .buttonStyle(.plain)
            } else {
                MathRichText(text: entry.problem.displayShortPrompt, size: 13, weight: .semibold)
                    .foregroundStyle(ChalkPalette.oledInk)
                    .lineLimit(3)

                Spacer()

                if entry.isSolutionRevealed {
                    HStack {
                        MathRichText(
                            text: entry.problem.correctAnswer,
                            size: 12,
                            weight: .bold,
                            design: .monospaced
                        )
                        .foregroundStyle(ChalkPalette.accent)
                        Spacer()
                        Button(intent: NextProblemIntent(lockScreenOnly: false, currentProblemId: entry.problem.id)) {
                            Image(systemName: "arrow.right")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(ChalkPalette.oledInk)
                        }
                        .buttonStyle(.plain)
                    }
                } else {
                    Button(intent: ToggleRevealIntent(problemId: entry.problem.id)) {
                        Text("Reveal Answer")
                            .font(ChalkFont.body(11, weight: .semibold))
                            .foregroundStyle(ChalkPalette.oledInk)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 6)
                            .background(Color.white.opacity(0.08))
                            .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .containerBackground(for: .widget) {
            ChalkPalette.oledScreen
        }
    }

    // MARK: - Home Screen Medium (Side-by-Side Diagram + Interactive Options)

    private var mediumHomeWidgetView: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                HStack(spacing: 6) {
                    Text("∑")
                        .font(ChalkFont.editorialTitle(13))
                        .foregroundStyle(ChalkPalette.oledScreen)
                        .frame(width: 19, height: 19)
                        .background(ChalkPalette.oledInk)
                        .clipShape(RoundedRectangle(cornerRadius: 4, style: .continuous))
                    Text(entry.problem.category)
                        .font(ChalkFont.body(12, weight: .semibold))
                        .foregroundStyle(ChalkPalette.oledInk)
                        .lineLimit(1)
                }
                Spacer()
                Button(intent: NextProblemIntent(lockScreenOnly: false, currentProblemId: entry.problem.id)) {
                    Label("Next", systemImage: "forward.end.fill")
                        .font(ChalkFont.body(11, weight: .semibold))
                        .foregroundStyle(ChalkPalette.oledMuted)
                }
                .buttonStyle(.plain)
            }

            if !entry.isLockscreenEnabled {
                Spacer()
                Text("Lock Screen Display Paused")
                    .font(ChalkFont.body(14, weight: .semibold))
                    .foregroundStyle(ChalkPalette.oledInk)
                Button(intent: ResumeWidgetIntent()) {
                    Text("Resume Widget")
                        .font(ChalkFont.body(12, weight: .semibold))
                        .foregroundStyle(ChalkPalette.oledScreen)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(ChalkPalette.oledInk)
                        .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                }
                .buttonStyle(.plain)
                Spacer()
            } else {
                HStack(alignment: .top, spacing: 10) {
                    MathRichText(text: entry.problem.prompt, size: 13, weight: .semibold)
                        .foregroundStyle(ChalkPalette.oledInk)
                        .lineLimit(3)
                        .frame(maxWidth: .infinity, alignment: .leading)

                    if let spec = entry.problem.resolvedDiagramSpec {
                        DiagramCanvasView(
                            spec: spec,
                            inkColor: ChalkPalette.oledInk,
                            mutedColor: ChalkPalette.oledMuted,
                            showGrid: false,
                            height: 60
                        )
                        .frame(width: 106)
                        .background(ChalkPalette.oledWidget)
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    }
                }

                Spacer(minLength: 0)

                widgetBottomActionBar(compact: true)
            }
        }
        .containerBackground(for: .widget) {
            ChalkPalette.oledScreen
        }
    }

    // MARK: - Home Screen Large (Full Drafting-Grid Diagram + Prompt + 2×2 Interactive Options)

    private var largeHomeWidgetView: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                HStack(spacing: 6) {
                    Text("∑")
                        .font(ChalkFont.editorialTitle(14))
                        .foregroundStyle(ChalkPalette.oledScreen)
                        .frame(width: 22, height: 22)
                        .background(ChalkPalette.oledInk)
                        .clipShape(RoundedRectangle(cornerRadius: 5, style: .continuous))
                    VStack(alignment: .leading, spacing: 1) {
                        Text(entry.problem.category)
                            .font(ChalkFont.body(12, weight: .semibold))
                            .foregroundStyle(ChalkPalette.oledInk)
                            .lineLimit(1)
                        Text(entry.problem.subject)
                            .font(ChalkFont.body(10, weight: .medium))
                            .foregroundStyle(ChalkPalette.oledMuted)
                            .lineLimit(1)
                    }
                }
                Spacer()
                Button(intent: NextProblemIntent(lockScreenOnly: false, currentProblemId: entry.problem.id)) {
                    Label("Next", systemImage: "forward.end.fill")
                        .font(ChalkFont.body(11, weight: .semibold))
                        .foregroundStyle(ChalkPalette.oledMuted)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(ChalkPalette.oledWidget)
                        .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                }
                .buttonStyle(.plain)
            }

            if !entry.isLockscreenEnabled {
                Spacer()
                Text("Display Paused")
                    .font(ChalkFont.editorialTitle(22))
                    .foregroundStyle(ChalkPalette.oledInk)
                Text("Resume widget display to keep problems rotating on your Home Screen and Lock Screen.")
                    .font(ChalkFont.body(13))
                    .foregroundStyle(ChalkPalette.oledMuted)
                Button(intent: ResumeWidgetIntent()) {
                    Text("Resume Widget")
                        .font(ChalkFont.body(13, weight: .semibold))
                        .foregroundStyle(ChalkPalette.oledScreen)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .background(ChalkPalette.oledInk)
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                }
                .buttonStyle(.plain)
                Spacer()
            } else {
                MathRichText(text: entry.problem.prompt, size: 15, weight: .semibold)
                    .foregroundStyle(ChalkPalette.oledInk)
                    .lineLimit(4)
                    .fixedSize(horizontal: false, vertical: true)

                if let spec = entry.problem.resolvedDiagramSpec {
                    DiagramCanvasView(
                        spec: spec,
                        inkColor: ChalkPalette.oledInk,
                        mutedColor: ChalkPalette.oledMuted,
                        showGrid: true,
                        height: 112
                    )
                    .background(ChalkPalette.oledWidget)
                    .overlay(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .stroke(ChalkPalette.oledBorder, lineWidth: 1)
                    )
                }

                Spacer(minLength: 0)

                if entry.isSolutionRevealed {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(spacing: 8) {
                            if let fb = entry.feedback {
                                Image(systemName: fb.isCorrect ? "checkmark.circle.fill" : "xmark.circle.fill")
                                    .foregroundStyle(fb.isCorrect ? Color(hex: 0x46B383) : Color(hex: 0xE66A5F))
                            }
                            MathRichText(
                                text: "Answer: \(entry.problem.correctAnswer)",
                                size: 13,
                                weight: .bold,
                                design: .monospaced
                            )
                            .foregroundStyle(ChalkPalette.oledInk)
                            Spacer()
                            Button(intent: NextProblemIntent(lockScreenOnly: false, currentProblemId: entry.problem.id)) {
                                Text("Next →")
                                    .font(ChalkFont.body(12, weight: .semibold))
                                    .foregroundStyle(ChalkPalette.accent)
                            }
                            .buttonStyle(.plain)
                        }
                        MathRichText(text: entry.problem.explanation, size: 12, weight: .regular)
                            .foregroundStyle(ChalkPalette.oledMuted)
                            .lineLimit(3)
                    }
                    .padding(10)
                    .background(ChalkPalette.oledWidget)
                    .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 9, style: .continuous)
                            .stroke(ChalkPalette.oledBorder, lineWidth: 1)
                    )
                } else if entry.problem.isMultipleChoice, let options = entry.problem.options {
                    let labels = ["A", "B", "C", "D"]
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 8) {
                        ForEach(Array(options.prefix(4).enumerated()), id: \.offset) { idx, opt in
                            Button(intent: SelectOptionIntent(problemId: entry.problem.id, optionIndex: idx)) {
                                HStack(spacing: 7) {
                                    Text(labels[idx])
                                        .font(ChalkFont.mono(11, weight: .bold))
                                        .foregroundStyle(ChalkPalette.oledMuted)
                                        .frame(width: 20, height: 20)
                                        .background(Color.white.opacity(0.06))
                                        .clipShape(RoundedRectangle(cornerRadius: 5, style: .continuous))
                                    MathRichText(text: opt, size: 13, weight: .semibold)
                                        .foregroundStyle(ChalkPalette.oledInk)
                                        .lineLimit(1)
                                        .minimumScaleFactor(0.8)
                                    Spacer(minLength: 0)
                                }
                                .padding(.horizontal, 10)
                                .padding(.vertical, 9)
                                .background(ChalkPalette.oledWidget)
                                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                                        .stroke(ChalkPalette.oledBorder, lineWidth: 1)
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                } else {
                    Button(intent: ToggleRevealIntent(problemId: entry.problem.id)) {
                        Text("Reveal Answer & Step")
                            .font(ChalkFont.body(13, weight: .semibold))
                            .foregroundStyle(ChalkPalette.oledScreen)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(ChalkPalette.oledInk)
                            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .containerBackground(for: .widget) {
            ChalkPalette.oledScreen
        }
    }

    @ViewBuilder
    private func widgetBottomActionBar(compact: Bool) -> some View {
        if entry.isSolutionRevealed {
            HStack(spacing: 8) {
                if let fb = entry.feedback {
                    Image(systemName: fb.isCorrect ? "checkmark.circle.fill" : "xmark.circle.fill")
                        .foregroundStyle(fb.isCorrect ? Color(hex: 0x46B383) : Color(hex: 0xE66A5F))
                }
                MathRichText(
                    text: "Answer: \(entry.problem.correctAnswer)",
                    size: 12,
                    weight: .bold,
                    design: .monospaced
                )
                .foregroundStyle(ChalkPalette.oledInk)
                .lineLimit(1)
                Spacer()
                Button(intent: NextProblemIntent(lockScreenOnly: false, currentProblemId: entry.problem.id)) {
                    Text("Next →")
                        .font(ChalkFont.body(12, weight: .semibold))
                        .foregroundStyle(ChalkPalette.accent)
                }
                .buttonStyle(.plain)
            }
        } else if entry.problem.isMultipleChoice, let options = entry.problem.options {
            HStack(spacing: 6) {
                ForEach(Array(options.prefix(4).enumerated()), id: \.offset) { idx, opt in
                    Button(intent: SelectOptionIntent(problemId: entry.problem.id, optionIndex: idx)) {
                        MathRichText(text: opt, size: compact ? 12 : 13, weight: .semibold)
                            .foregroundStyle(ChalkPalette.oledInk)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 7)
                            .background(ChalkPalette.oledWidget)
                            .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 7, style: .continuous)
                                    .stroke(ChalkPalette.oledBorder, lineWidth: 1)
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
        } else {
            Button(intent: ToggleRevealIntent(problemId: entry.problem.id)) {
                Text("Reveal Answer & Step")
                    .font(ChalkFont.body(12, weight: .semibold))
                    .foregroundStyle(ChalkPalette.oledScreen)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 7)
                    .background(ChalkPalette.oledInk)
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            }
            .buttonStyle(.plain)
        }
    }
}

@main
struct LemmaWidgetBundle: WidgetBundle {
    var body: some Widget {
        LemmaWidget()
    }
}

struct LemmaWidget: Widget {
    let kind: String = "LemmaWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: LemmaTimelineProvider()) { entry in
            LemmaWidgetView(entry: entry)
        }
        .configurationDisplayName("Lemma")
        .description("Glanceable math on your Lock Screen, and full diagram problems on your Home Screen.")
        .supportedFamilies([.accessoryRectangular, .accessoryInline, .systemSmall, .systemMedium, .systemLarge])
    }
}
