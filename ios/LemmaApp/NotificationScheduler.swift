// NotificationScheduler.swift
// Schedules Lock Screen Rich Notifications with crisp PNG diagram attachments rendered from DiagramCanvasView,
// plus native Lock Screen quick-answer action buttons (no unlock required to view figure or answer).

import Foundation
import SwiftUI
import UIKit
import UserNotifications

final class NotificationScheduler: NSObject, UNUserNotificationCenterDelegate {
    static let shared = NotificationScheduler()

    static let mcqCategoryID = "LEMMA_MCQ"
    static let revealCategoryID = "LEMMA_REVEAL"
    static let openProblemNotification = Notification.Name("LemmaOpenProblemNotification")

    private var pendingProblemId: String?

    private override init() {
        super.init()
    }

    /// Consumes a problem ID captured from a cold-start notification tap.
    func consumePendingProblemId() -> String? {
        defer { pendingProblemId = nil }
        return pendingProblemId
    }

    func registerCategoriesAndDelegate() {
        let center = UNUserNotificationCenter.current()
        center.delegate = self

        let optA = UNNotificationAction(identifier: "OPTION_0", title: "Choose A", options: [])
        let optB = UNNotificationAction(identifier: "OPTION_1", title: "Choose B", options: [])
        let optC = UNNotificationAction(identifier: "OPTION_2", title: "Choose C", options: [])
        let optD = UNNotificationAction(identifier: "OPTION_3", title: "Choose D", options: [])

        let mcqCategory = UNNotificationCategory(
            identifier: Self.mcqCategoryID,
            actions: [optA, optB, optC, optD],
            intentIdentifiers: [],
            options: [.customDismissAction]
        )

        let openPractice = UNNotificationAction(
            identifier: "OPEN_PRACTICE",
            title: "Open & Reveal Step",
            options: [.foreground]
        )

        let revealCategory = UNNotificationCategory(
            identifier: Self.revealCategoryID,
            actions: [openPractice],
            intentIdentifiers: [],
            options: []
        )

        center.setNotificationCategories([mcqCategory, revealCategory])
    }

    /// Schedules the daily 09:00 rich notification, prioritizing diagram problems in the queue
    /// so diagram questions expand natively at full width on the Lock Screen.
    @MainActor
    func scheduleDailyProblemNotification(state: LemmaState) {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: ["lemma.daily.reminder"])

        let problem = state.queue.first(where: { $0.hasVisualDiagram }) ?? state.currentProblem
        guard let problem else { return }

        let content = buildNotificationContent(for: problem)

        var components = DateComponents()
        components.hour = 9
        components.minute = 0

        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
        let request = UNNotificationRequest(identifier: "lemma.daily.reminder", content: content, trigger: trigger)
        center.add(request)
    }

    /// Schedules an immediate short-delay Rich Notification preview (default 5 seconds)
    /// so users and App Store reviewers can verify Lock Screen diagram expansion on demand.
    @MainActor
    func schedulePreviewNotification(state: LemmaState, delaySeconds: TimeInterval = 5) {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: ["lemma.preview.reminder"])

        let problem = state.queue.first(where: { $0.hasVisualDiagram }) ?? state.currentProblem
        guard let problem else { return }

        let content = buildNotificationContent(for: problem)
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: max(1, delaySeconds), repeats: false)
        let request = UNNotificationRequest(identifier: "lemma.preview.reminder", content: content, trigger: trigger)
        center.add(request)
    }

    @MainActor
    private func buildNotificationContent(for problem: MathProblem) -> UNMutableNotificationContent {
        let content = UNMutableNotificationContent()
        content.title = "\(problem.category) · \(problem.subject)"
        content.body = buildNotificationBody(for: problem)
        content.sound = .default
        content.userInfo = ["problemId": problem.id]
        content.categoryIdentifier = problem.isMultipleChoice ? Self.mcqCategoryID : Self.revealCategoryID

        if let spec = problem.resolvedDiagramSpec,
           let attachment = renderDiagramAttachment(spec: spec, problemId: problem.id) {
            content.attachments = [attachment]
        }

        return content
    }

    private func buildNotificationBody(for problem: MathProblem) -> String {
        guard problem.isMultipleChoice, let options = problem.options else {
            return problem.prompt
        }
        let labels = ["A", "B", "C", "D"]
        let choices = options.prefix(4).enumerated().map { idx, val in
            "\(labels[idx])) \(val)"
        }.joined(separator: "   ")
        return "\(problem.prompt)\n\(choices)"
    }

    /// Renders `DiagramCanvasView` offscreen into a high-DPI PNG attachment for Lock Screen notification expansion.
    @MainActor
    private func renderDiagramAttachment(spec: DiagramSpec, problemId: String) -> UNNotificationAttachment? {
        let cardView = VStack(spacing: 0) {
            DiagramCanvasView(
                spec: spec,
                inkColor: ChalkPalette.inkPrimary,
                mutedColor: ChalkPalette.inkSecondary,
                showGrid: true,
                height: 200
            )
        }
        .padding(18)
        .frame(width: 420)
        .background(ChalkPalette.surfaceCanvas)

        let renderer = ImageRenderer(content: cardView)
        renderer.scale = 3.0

        guard let uiImage = renderer.uiImage,
              let pngData = uiImage.pngData() else {
            return nil
        }

        let safeID = problemId.replacingOccurrences(of: "/", with: "_")
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("lemma_diagram_\(safeID).png")
        do {
            try pngData.write(to: url, options: .atomic)
            return try UNNotificationAttachment(identifier: "diagram_\(safeID)", url: url, options: nil)
        } catch {
            return nil
        }
    }

    // MARK: - UNUserNotificationCenterDelegate

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .list, .sound])
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        let problemId = response.notification.request.content.userInfo["problemId"] as? String ?? ""
        let actionId = response.actionIdentifier

        DispatchQueue.main.async {
            let store = AppGroupStore.shared
            store.reloadFromDisk()

            if actionId.hasPrefix("OPTION_"),
               let idx = Int(actionId.replacingOccurrences(of: "OPTION_", with: "")) {
                if let problem = store.problem(withId: problemId),
                   let options = problem.options,
                   idx >= 0, idx < options.count {
                    let isCorrect = (idx == problem.correctIndex)
                    store.recordAnswer(
                        for: problem,
                        submittedAnswer: options[idx],
                        selectedOptionIndex: idx,
                        isCorrect: isCorrect,
                        advanceQueue: false
                    )
                }
            } else if actionId == "OPEN_PRACTICE" || actionId == UNNotificationDefaultActionIdentifier {
                if !problemId.isEmpty {
                    self.pendingProblemId = problemId
                    NotificationCenter.default.post(
                        name: Self.openProblemNotification,
                        object: nil,
                        userInfo: ["problemId": problemId]
                    )
                }
            }

            completionHandler()
        }
    }
}
