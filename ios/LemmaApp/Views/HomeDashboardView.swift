// HomeDashboardView.swift
// Home tab: Study Ledger KPI strip, live OLED Lock Screen Widget preview, and clickable 48h timeline queue.

import SwiftUI

struct HomeDashboardView: View {
    @EnvironmentObject private var store: AppGroupStore
    let scrollToTopToken: Int
    let onOpenPractice: (Int) -> Void

    @State private var showWidgetGuideSheet = false

    private var state: LemmaState { store.state }

    var body: some View {
        NavigationStack {
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        Color.clear.frame(height: 1).id("home-top")

                        // Header
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Study Ledger")
                                .font(ChalkFont.editorialTitle(34))
                                .foregroundStyle(ChalkPalette.inkPrimary)
                            Text(
                                state.preferences.lockscreenEnabled
                                    ? "Surfacing \(state.preferences.category) on your lock screen every \(state.preferences.refreshIntervalHours)h."
                                    : "Lock screen widget is paused. Resume anytime below or in Settings."
                            )
                            .font(ChalkFont.body(14))
                            .foregroundStyle(ChalkPalette.inkSecondary)
                        }

                        // KPI Ledger
                        MetricLedgerStrip(
                            streak: state.streak,
                            solvedCount: state.solvedCount,
                            mistakeCount: state.mistakeBank.count,
                            cadenceHours: state.preferences.refreshIntervalHours
                        )

                        // Live OLED Lock Screen Widget Preview
                        oledWidgetPreviewCard

                        // Primary Action
                        Button {
                            onOpenPractice(state.currentProblemIndex)
                        } label: {
                            HStack {
                                Text("Start Practice Session")
                                Spacer()
                                Image(systemName: "arrow.right")
                                    .font(.system(size: 14, weight: .semibold))
                            }
                            .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(ChalkPrimaryButtonStyle())

                        // Upcoming 48-Hour Widget Queue
                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                Text("Upcoming 48-Hour Queue")
                                    .font(ChalkFont.body(14, weight: .bold))
                                    .foregroundStyle(ChalkPalette.inkPrimary)
                                Spacer()
                                Label("Every \(state.preferences.refreshIntervalHours)h", systemImage: "clock")
                                    .font(ChalkFont.mono(12))
                                    .foregroundStyle(ChalkPalette.inkMuted)
                            }

                            VStack(spacing: 8) {
                                ForEach(Array(state.queue.prefix(6).enumerated()), id: \.element.id) { idx, problem in
                                    let isCurrent = idx == state.currentProblemIndex
                                    let offset = ((idx - state.currentProblemIndex + state.queue.count) % max(1, state.queue.count)) * state.preferences.refreshIntervalHours
                                    Button {
                                        onOpenPractice(idx)
                                    } label: {
                                        HStack(spacing: 12) {
                                            Text(isCurrent ? "NOW" : "+\(offset)h")
                                                .font(ChalkFont.mono(12, weight: .semibold))
                                                .foregroundStyle(isCurrent ? ChalkPalette.accentInk : ChalkPalette.inkMuted)
                                                .frame(width: 44, alignment: .leading)

                                            MathRichText(
                                                text: problem.displayShortPrompt,
                                                size: 14,
                                                weight: isCurrent ? .semibold : .regular
                                            )
                                            .foregroundStyle(ChalkPalette.inkPrimary)
                                            .lineLimit(1)

                                            Spacer()

                                            Image(systemName: "chevron.right")
                                                .font(.system(size: 11, weight: .semibold))
                                                .foregroundStyle(ChalkPalette.inkMuted)
                                        }
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 11)
                                        .background(isCurrent ? ChalkPalette.accentSoft : ChalkPalette.surfaceCanvas)
                                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                                .stroke(isCurrent ? ChalkPalette.accent : Color.clear, lineWidth: 1)
                                        )
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                        .chalkCard()
                    }
                    .padding(.horizontal, 18)
                    .padding(.top, 12)
                    .padding(.bottom, 32)
                    .frame(maxWidth: 720)
                    .frame(maxWidth: .infinity)
                }
                .background(ChalkPalette.surfaceCanvas)
                .refreshable {
                    store.refreshQueue()
                }
                .onChange(of: scrollToTopToken) { _, _ in
                    withAnimation(.easeOut(duration: 0.25)) {
                        proxy.scrollTo("home-top", anchor: .top)
                    }
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    HStack(spacing: 8) {
                        Text("∑")
                            .font(ChalkFont.editorialTitle(17))
                            .foregroundStyle(ChalkPalette.surfaceElevated)
                            .frame(width: 24, height: 24)
                            .background(ChalkPalette.inkPrimary)
                            .clipShape(RoundedRectangle(cornerRadius: 5, style: .continuous))
                        Text("Math Lock")
                            .font(ChalkFont.body(15, weight: .bold))
                            .foregroundStyle(ChalkPalette.inkPrimary)
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showWidgetGuideSheet = true
                    } label: {
                        Label("Add Widget", systemImage: "iphone.gen3")
                            .font(ChalkFont.body(13, weight: .semibold))
                            .foregroundStyle(ChalkPalette.accentInk)
                    }
                }
            }
            .sheet(isPresented: $showWidgetGuideSheet) {
                LockScreenGuideSheet()
                    .presentationDetents([.medium])
                    .presentationDragIndicator(.visible)
            }
        }
    }

    private var oledWidgetPreviewCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                HStack(spacing: 6) {
                    Circle()
                        .fill(state.preferences.lockscreenEnabled ? ChalkPalette.accent : ChalkPalette.oledMuted)
                        .frame(width: 7, height: 7)
                    Text(state.preferences.lockscreenEnabled ? "Lock Screen Active" : "Lock Screen Paused")
                        .font(ChalkFont.body(12, weight: .semibold))
                        .foregroundStyle(ChalkPalette.oledInk)
                }
                Spacer()
                Button {
                    store.advanceProblem()
                } label: {
                    HStack(spacing: 4) {
                        Text("Next")
                        Image(systemName: "forward.end.fill")
                            .font(.system(size: 10))
                    }
                    .font(ChalkFont.body(12, weight: .semibold))
                    .foregroundStyle(ChalkPalette.oledMuted)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 5)
                    .background(Color.white.opacity(0.06))
                    .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                }
                .buttonStyle(.plain)
            }

            if !state.preferences.lockscreenEnabled {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Widget display paused")
                        .font(ChalkFont.body(15, weight: .semibold))
                        .foregroundStyle(ChalkPalette.oledInk)
                    Text("Problems are hidden on your keyguard until you resume.")
                        .font(ChalkFont.body(13))
                        .foregroundStyle(ChalkPalette.oledMuted)
                    Button("Resume Lock Screen Widget") {
                        store.setLockscreenEnabled(true)
                    }
                    .font(ChalkFont.body(13, weight: .semibold))
                    .foregroundStyle(ChalkPalette.oledScreen)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(ChalkPalette.oledInk)
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    .padding(.top, 4)
                }
            } else if let problem = state.currentProblem {
                VStack(alignment: .leading, spacing: 8) {
                    Text("\(problem.category) · \(problem.subject)")
                        .font(ChalkFont.body(12, weight: .medium))
                        .foregroundStyle(ChalkPalette.oledMuted)

                    MathRichText(text: problem.prompt, size: 16, weight: .semibold)
                        .foregroundStyle(ChalkPalette.oledInk)
                        .fixedSize(horizontal: false, vertical: true)

                    if let kind = problem.nativeDiagramKind {
                        DiagramCanvasView(
                            kind: kind,
                            inkColor: ChalkPalette.oledInk,
                            mutedColor: ChalkPalette.oledMuted,
                            showGrid: false,
                            height: 92
                        )
                        .background(Color.white.opacity(0.03))
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    }
                }
            }
        }
        .padding(18)
        .background(ChalkPalette.oledScreen)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(ChalkPalette.oledBorder, lineWidth: 1)
        )
        .shadow(color: ChalkPalette.inkPrimary.opacity(0.22), radius: 18, x: 0, y: 10)
    }
}

struct LockScreenGuideSheet: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 18) {
                Text("Add Lemma to Your Lock Screen")
                    .font(ChalkFont.editorialTitle(26))
                    .foregroundStyle(ChalkPalette.inkPrimary)

                VStack(alignment: .leading, spacing: 14) {
                    guideStep(number: "01", text: "Touch and hold your iPhone Lock Screen, then tap Customize.")
                    guideStep(number: "02", text: "Tap the widget area directly below the clock.")
                    guideStep(number: "03", text: "Select Lemma and add the Rectangular Lock Screen widget.")
                    guideStep(number: "04", text: "Tap any option directly on the keyguard to answer or reveal steps without unlocking.")
                }

                Spacer()
            }
            .padding(22)
            .background(ChalkPalette.surfaceCanvas)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(ChalkPalette.inkPrimary)
                            .frame(width: 28, height: 28)
                            .background(ChalkPalette.surfaceRecessed)
                            .clipShape(Circle())
                    }
                    .accessibilityLabel("Close")
                }
            }
        }
    }

    private func guideStep(number: String, text: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Text(number)
                .font(ChalkFont.mono(12, weight: .semibold))
                .foregroundStyle(ChalkPalette.accentInk)
                .padding(.top, 2)
            Text(text)
                .font(ChalkFont.body(14))
                .foregroundStyle(ChalkPalette.inkPrimary)
        }
    }
}
