// ChalkControls.swift
// Tactile native controls implementing DESIGN.md ("Chalk & Ledger") + ui-craft micro-interactions.

import SwiftUI
import UIKit

struct ChalkPrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(ChalkFont.body(15, weight: .semibold))
            .foregroundStyle(ChalkPalette.surfaceElevated)
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(ChalkPalette.inkPrimary.opacity(configuration.isPressed ? 0.85 : 1.0))
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            .scaleEffect(configuration.isPressed ? 0.985 : 1.0)
            .animation(.easeOut(duration: 0.14), value: configuration.isPressed)
    }
}

struct ChalkSecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(ChalkFont.body(14, weight: .semibold))
            .foregroundStyle(ChalkPalette.inkPrimary)
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(configuration.isPressed ? ChalkPalette.surfaceRecessed : ChalkPalette.surfaceElevated)
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .stroke(ChalkPalette.borderStrong, lineWidth: 1)
            )
            .animation(.easeOut(duration: 0.14), value: configuration.isPressed)
    }
}

/// Tactile Hold-to-Confirm control: fills vermilion over ~0.95s, drains smoothly if released early.
struct HoldToConfirmButton: View {
    let label: String
    let holdingLabel: String
    let systemImage: String
    let duration: Double
    let onConfirm: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isHolding = false
    @State private var progress: CGFloat = 0
    @State private var confirmed = false
    @State private var holdTask: Task<Void, Never>?

    init(
        label: String,
        holdingLabel: String = "Keep holding…",
        systemImage: String,
        duration: Double = 0.95,
        onConfirm: @escaping () -> Void
    ) {
        self.label = label
        self.holdingLabel = holdingLabel
        self.systemImage = systemImage
        self.duration = duration
        self.onConfirm = onConfirm
    }

    var body: some View {
        ZStack(alignment: .leading) {
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(confirmed ? ChalkPalette.stateCorrectBg : ChalkPalette.surfaceElevated)

            GeometryReader { geo in
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(ChalkPalette.accent)
                    .frame(width: geo.size.width * progress)
            }
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))

            HStack(spacing: 8) {
                Image(systemName: confirmed ? "checkmark" : systemImage)
                    .font(.system(size: 13, weight: .semibold))
                Text(confirmed ? "Done" : (isHolding ? holdingLabel : label))
                    .font(ChalkFont.body(14, weight: .semibold))
            }
            .foregroundStyle(
                confirmed
                    ? ChalkPalette.stateCorrect
                    : (isHolding ? Color.white : ChalkPalette.inkPrimary)
            )
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity)
        }
        .fixedSize(horizontal: false, vertical: true)
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .stroke(
                    confirmed
                        ? ChalkPalette.stateCorrect
                        : (isHolding ? ChalkPalette.accent : ChalkPalette.borderStrong),
                    lineWidth: 1
                )
        )
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in
                    if !isHolding { startHold() }
                }
                .onEnded { _ in
                    cancelHold()
                }
        )
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
        .accessibilityHint("Press and hold to confirm")
        .accessibilityAddTraits(.isButton)
        .accessibilityAction {
            // VoiceOver direct activation fallback
            triggerConfirm()
        }
        .onDisappear {
            holdTask?.cancel()
        }
    }

    private func startHold() {
        holdTask?.cancel()
        isHolding = true
        confirmed = false

        let impact = UIImpactFeedbackGenerator(style: .light)
        impact.impactOccurred()

        withAnimation(reduceMotion ? .none : .linear(duration: duration)) {
            progress = 1.0
        }

        holdTask = Task {
            try? await Task.sleep(for: .seconds(duration))
            guard !Task.isCancelled else { return }
            await MainActor.run {
                triggerConfirm()
            }
        }
    }

    private func cancelHold() {
        holdTask?.cancel()
        guard isHolding else { return }
        isHolding = false
        withAnimation(reduceMotion ? .none : .easeOut(duration: 0.22)) {
            progress = 0
        }
    }

    private func triggerConfirm() {
        isHolding = false
        progress = 0
        confirmed = true

        let notif = UINotificationFeedbackGenerator()
        notif.notificationOccurred(.success)
        onConfirm()

        Task {
            try? await Task.sleep(for: .seconds(1.2))
            await MainActor.run {
                confirmed = false
            }
        }
    }
}

/// Horizontal typographic KPI ledger (no icon-box chrome).
struct MetricLedgerStrip: View {
    let streak: Int
    let solvedCount: Int
    let mistakeCount: Int
    let cadenceHours: Int

    var body: some View {
        HStack(spacing: 0) {
            metricCell(label: "Streak", value: "\(streak)", accent: true)
            hairlineDivider
            metricCell(label: "Solved", value: "\(solvedCount)", accent: false)
            hairlineDivider
            metricCell(label: "Mistakes", value: "\(mistakeCount)", accent: false)
            hairlineDivider
            metricCell(label: "Cadence", value: "\(cadenceHours)h", accent: false)
        }
        .background(ChalkPalette.surfaceElevated)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(ChalkPalette.borderSubtle, lineWidth: 1)
        )
    }

    private var hairlineDivider: some View {
        Rectangle()
            .fill(ChalkPalette.borderSubtle)
            .frame(width: 1)
            .padding(.vertical, 12)
    }

    private func metricCell(label: String, value: String, accent: Bool) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(label)
                .font(ChalkFont.body(11, weight: .semibold))
                .foregroundStyle(ChalkPalette.inkSecondary)
            Text(value)
                .font(ChalkFont.mono(22, weight: .semibold))
                .monospacedDigit()
                .foregroundStyle(accent ? ChalkPalette.accentInk : ChalkPalette.inkPrimary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 12)
        .padding(.vertical, 14)
    }
}
