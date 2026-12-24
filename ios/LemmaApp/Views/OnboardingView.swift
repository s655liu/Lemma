// OnboardingView.swift
// 4-step Chalk & Ledger setup flow (Level -> Track -> Topics -> Cadence).

import SwiftUI
import UIKit

struct OnboardingView: View {
    @EnvironmentObject private var store: AppGroupStore

    @State private var step: Int = 1
    @State private var selectedLevel: EducationLevel = .highschool
    @State private var selectedCategory: String = "SAT/ACT Prep"
    @State private var selectedSubjects: Set<String> = ["Heart of Algebra"]
    @State private var selectedCadence: Int = 12

    private let stepLabels = [
        "Education level",
        "Curriculum track",
        "Focus topics",
        "Refresh cadence"
    ]

    private var availableCategories: [String] {
        selectedLevel.categories
    }

    private var availableSubjects: [String] {
        EducationLevel.subjects(for: selectedCategory)
    }

    var body: some View {
        ZStack {
            ChalkPalette.surfaceCanvas.ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    // Brand Stamp
                    HStack(spacing: 10) {
                        Text("∑")
                            .font(ChalkFont.editorialTitle(20))
                            .foregroundStyle(ChalkPalette.surfaceElevated)
                            .frame(width: 30, height: 30)
                            .background(ChalkPalette.inkPrimary)
                            .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                        Text("Lemma")
                            .font(ChalkFont.body(16, weight: .bold))
                            .foregroundStyle(ChalkPalette.inkPrimary)
                    }

                    VStack(alignment: .leading, spacing: 20) {
                        // Progress Header
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Text("Step 0\(step) / 04")
                                    .font(ChalkFont.mono(12, weight: .medium))
                                    .foregroundStyle(ChalkPalette.inkMuted)
                                Spacer()
                                Text(stepLabels[step - 1])
                                    .font(ChalkFont.body(13, weight: .semibold))
                                    .foregroundStyle(ChalkPalette.inkSecondary)
                            }

                            GeometryReader { geo in
                                ZStack(alignment: .leading) {
                                    Capsule()
                                        .fill(ChalkPalette.surfaceRecessed)
                                        .frame(height: 3)
                                    Capsule()
                                        .fill(ChalkPalette.accent)
                                        .frame(width: geo.size.width * CGFloat(step) / 4.0, height: 3)
                                        .animation(.easeOut(duration: 0.24), value: step)
                                }
                            }
                            .frame(height: 3)
                        }

                        // Step Content
                        stepContent

                        Divider().overlay(ChalkPalette.borderSubtle)

                        // Footer Actions
                        HStack {
                            if step > 1 {
                                Button {
                                    withAnimation(.easeOut(duration: 0.18)) {
                                        step -= 1
                                    }
                                } label: {
                                    HStack(spacing: 6) {
                                        Image(systemName: "arrow.left")
                                            .font(.system(size: 13, weight: .semibold))
                                        Text("Back")
                                    }
                                }
                                .buttonStyle(ChalkSecondaryButtonStyle())
                            }

                            Spacer()

                            Button {
                                handleContinue()
                            } label: {
                                HStack(spacing: 6) {
                                    Text(step == 4 ? "Start Learning" : "Continue")
                                    Image(systemName: "arrow.right")
                                        .font(.system(size: 13, weight: .semibold))
                                }
                            }
                            .buttonStyle(ChalkPrimaryButtonStyle())
                        }
                    }
                    .chalkCard(padding: 22)
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 28)
                .frame(maxWidth: 600)
                .frame(maxWidth: .infinity)
            }
        }
    }

    @ViewBuilder
    private var stepContent: some View {
        switch step {
        case 1:
            VStack(alignment: .leading, spacing: 14) {
                Text("Choose your math level")
                    .font(ChalkFont.editorialTitle(30))
                    .foregroundStyle(ChalkPalette.inkPrimary)
                Text("Lemma surfaces one focused problem directly on your iPhone lock screen at the interval you choose.")
                    .font(ChalkFont.body(14))
                    .foregroundStyle(ChalkPalette.inkSecondary)

                VStack(spacing: 10) {
                    ForEach(EducationLevel.allCases) { level in
                        selectionRow(
                            title: level.title,
                            tag: level.tag,
                            subtitle: level.summary,
                            selected: selectedLevel == level
                        ) {
                            selectedLevel = level
                        }
                    }
                }
                .padding(.top, 4)
            }

        case 2:
            VStack(alignment: .leading, spacing: 14) {
                Text("Pick your primary track")
                    .font(ChalkFont.editorialTitle(30))
                    .foregroundStyle(ChalkPalette.inkPrimary)
                Text("Select the exam, course, or competition stream queued to your lock screen widget.")
                    .font(ChalkFont.body(14))
                    .foregroundStyle(ChalkPalette.inkSecondary)

                VStack(spacing: 10) {
                    ForEach(availableCategories, id: \.self) { category in
                        let topics = EducationLevel.subjects(for: category).joined(separator: " · ")
                        selectionRow(
                            title: category,
                            tag: nil,
                            subtitle: topics,
                            selected: selectedCategory == category
                        ) {
                            selectedCategory = category
                        }
                    }
                }
                .padding(.top, 4)
            }

        case 3:
            VStack(alignment: .leading, spacing: 14) {
                Text("Select focus topics")
                    .font(ChalkFont.editorialTitle(30))
                    .foregroundStyle(ChalkPalette.inkPrimary)
                Text("Choose one or more areas inside \(selectedCategory).")
                    .font(ChalkFont.body(14))
                    .foregroundStyle(ChalkPalette.inkSecondary)

                VStack(spacing: 10) {
                    ForEach(availableSubjects, id: \.self) { subject in
                        let isOn = selectedSubjects.contains(subject)
                        Button {
                            if isOn {
                                if selectedSubjects.count > 1 {
                                    selectedSubjects.remove(subject)
                                }
                            } else {
                                selectedSubjects.insert(subject)
                            }
                        } label: {
                            HStack(spacing: 12) {
                                Image(systemName: isOn ? "checkmark.square.fill" : "square")
                                    .font(.system(size: 16, weight: .semibold))
                                    .foregroundStyle(isOn ? ChalkPalette.accent : ChalkPalette.inkMuted)
                                Text(subject)
                                    .font(ChalkFont.body(15, weight: .medium))
                                    .foregroundStyle(ChalkPalette.inkPrimary)
                                Spacer()
                            }
                            .padding(.horizontal, 14)
                            .padding(.vertical, 13)
                            .background(isOn ? ChalkPalette.surfaceElevated : ChalkPalette.surfaceCanvas)
                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .stroke(isOn ? ChalkPalette.inkPrimary : ChalkPalette.borderSubtle, lineWidth: isOn ? 1.5 : 1)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.top, 4)
            }

        default:
            VStack(alignment: .leading, spacing: 14) {
                Text("Set refresh cadence")
                    .font(ChalkFont.editorialTitle(30))
                    .foregroundStyle(ChalkPalette.inkPrimary)
                Text("How often your lock screen timeline swaps to a new problem. Minimum is 3 hours for battery efficiency.")
                    .font(ChalkFont.body(14))
                    .foregroundStyle(ChalkPalette.inkSecondary)

                VStack(spacing: 10) {
                    cadenceRow(hours: 3, subtitle: "8 problems/day — intensive battery-safe ceiling")
                    cadenceRow(hours: 6, subtitle: "4 problems/day — steady daily rotation")
                    cadenceRow(hours: 12, tag: "Default", subtitle: "2 problems/day — morning and evening glance")
                    cadenceRow(hours: 24, subtitle: "1 problem/day — single focused daily challenge")
                }
                .padding(.top, 4)
            }
        }
    }

    private func cadenceRow(hours: Int, tag: String? = nil, subtitle: String) -> some View {
        selectionRow(
            title: "Every \(hours) hours",
            tag: tag,
            subtitle: subtitle,
            selected: selectedCadence == hours
        ) {
            selectedCadence = hours
        }
    }

    private func selectionRow(
        title: String,
        tag: String?,
        subtitle: String,
        selected: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            action()
        } label: {
            HStack(alignment: .center, spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 8) {
                        Text(title)
                            .font(ChalkFont.body(15, weight: .semibold))
                            .foregroundStyle(ChalkPalette.inkPrimary)
                        if let tag {
                            Text(tag)
                                .font(ChalkFont.mono(11, weight: .medium))
                                .foregroundStyle(selected ? ChalkPalette.accentInk : ChalkPalette.inkSecondary)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(selected ? ChalkPalette.accentSoft : ChalkPalette.surfaceRecessed)
                                .clipShape(RoundedRectangle(cornerRadius: 4, style: .continuous))
                        }
                    }
                    Text(subtitle)
                        .font(ChalkFont.body(13))
                        .foregroundStyle(ChalkPalette.inkSecondary)
                        .multilineTextAlignment(.leading)
                }

                Spacer()

                ZStack {
                    Circle()
                        .fill(selected ? ChalkPalette.inkPrimary : Color.clear)
                        .frame(width: 22, height: 22)
                        .overlay(
                            Circle()
                                .stroke(selected ? ChalkPalette.inkPrimary : ChalkPalette.borderStrong, lineWidth: 1.5)
                        )
                    if selected {
                        Image(systemName: "checkmark")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(ChalkPalette.surfaceElevated)
                    }
                }
            }
            .padding(14)
            .background(selected ? ChalkPalette.surfaceElevated : ChalkPalette.surfaceCanvas)
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .stroke(selected ? ChalkPalette.inkPrimary : ChalkPalette.borderSubtle, lineWidth: selected ? 1.5 : 1)
            )
        }
        .buttonStyle(.plain)
    }

    @MainActor
    private func handleContinue() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        if step == 1 {
            if !availableCategories.contains(selectedCategory), let first = availableCategories.first {
                selectedCategory = first
                selectedSubjects = Set([EducationLevel.subjects(for: first).first ?? "General Practice"])
            }
            withAnimation(.easeOut(duration: 0.18)) { step = 2 }
        } else if step == 2 {
            let valid = Set(availableSubjects)
            if selectedSubjects.intersection(valid).isEmpty, let first = availableSubjects.first {
                selectedSubjects = [first]
            }
            withAnimation(.easeOut(duration: 0.18)) { step = 3 }
        } else if step == 3 {
            withAnimation(.easeOut(duration: 0.18)) { step = 4 }
        } else {
            store.completeOnboarding(
                level: selectedLevel,
                category: selectedCategory,
                subjects: Array(selectedSubjects),
                refreshHours: selectedCadence
            )
            if store.state.preferences.notificationsEnabled {
                NotificationScheduler.shared.scheduleDailyProblemNotification(state: store.state)
            }
        }
    }
}
