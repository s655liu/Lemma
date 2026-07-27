// LockScreenWidget.swift
// Native iOS 17+ WidgetKit Lock Screen Widget with AppIntent keyguard support

import WidgetKit
import SwiftUI
import AppIntents

struct LockScreenEntry: TimelineEntry {
    let date: Date
    let problem: MathProblemItem
}

struct LockScreenWidgetProvider: TimelineProvider {
    func placeholder(in context: Context) -> LockScreenEntry {
        LockScreenEntry(
            date: Date(),
            problem: MathProblemItem(id: "demo", prompt: "3x + 7 = 22, x = ?", options: ["3", "4", "5", "6"], correctIndex: 2, category: "SAT Prep", explanation: "3x = 15 => x = 5")
        )
    }

    func getSnapshot(in context: Context, completion: @escaping (LockScreenEntry) -> Void) {
        completion(placeholder(in: context))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<LockScreenEntry>) -> Void) {
        let defaults = UserDefaults(suiteName: AppGroupManager.appGroupID)
        let hours = defaults?.integer(forKey: "refresh_hours") ?? 12
        let cadenceHours = hours > 0 ? hours : 12

        var entries: [LockScreenEntry] = []
        let currentDate = Date()

        // Read queue from App Group
        if let data = defaults?.data(forKey: "problem_queue"),
           let queue = try? JSONDecoder().decode([MathProblemItem].self, from: data), !queue.isEmpty {
            for (index, item) in queue.enumerated() {
                let entryDate = Calendar.current.date(byAdding: .hour, value: index * cadenceHours, to: currentDate)!
                entries.append(LockScreenEntry(date: entryDate, problem: item))
            }
        } else {
            entries.append(placeholder(in: context))
        }

        let timeline = Timeline(entries: entries, policy: .atEnd)
        completion(timeline)
    }
}

// iOS 17 Interactive Intent for keyguard 1-tap option selection
struct SelectOptionIntent: AppIntent {
    static var title: LocalizedStringResource = "Select Option"

    @Parameter(title: "Option Index")
    var optionIndex: Int

    init() {}
    init(optionIndex: Int) {
        self.optionIndex = optionIndex
    }

    func perform() async throws -> some IntentResult {
        // Record user response in App Group & increment streak
        let defaults = UserDefaults(suiteName: AppGroupManager.appGroupID)
        let currentStreak = defaults?.integer(forKey: "user_streak") ?? 0
        defaults?.set(currentStreak + 1, forKey: "user_streak")
        WidgetCenter.shared.reloadAllTimelines()
        return .result()
    }
}

struct LockScreenWidgetEntryView: View {
    var entry: LockScreenWidgetProvider.Entry

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text("∑ \(entry.problem.category)")
                    .font(.caption2)
                    .fontWeight(.bold)
                    .foregroundColor(.purple)
                Spacer()
            }

            Text(entry.problem.prompt)
                .font(.footnote)
                .fontWeight(.semibold)
                .lineLimit(2)

            HStack(spacing: 4) {
                ForEach(0..<entry.problem.options.count, id: \.self) { idx in
                    Button(intent: SelectOptionIntent(optionIndex: idx)) {
                        Text(entry.problem.options[idx])
                            .font(.caption2)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 2)
                            .background(Color.white.opacity(0.15))
                            .cornerRadius(4)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(8)
    }
}

@main
struct LockScreenWidget: Widget {
    let kind: String = "LockScreenWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: LockScreenWidgetProvider()) { entry in
            LockScreenWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("Math Lock")
        .description("Surfaces a bite-sized math problem on your keyguard lock screen.")
        .supportedFamilies([.accessoryRectangular, .systemSmall])
    }
}
