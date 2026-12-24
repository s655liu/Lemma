// SettingsView.swift
// Settings tab: Keyguard toggle, just-in-time notification permissions, Quiet Hours, track/cadence pickers, and Hold-to-Confirm setup reset.

import SwiftUI
import UserNotifications

struct SettingsView: View {
    @EnvironmentObject private var store: AppGroupStore
    let scrollToTopToken: Int

    @State private var notificationStatusNote: String? = nil

    private static let privacyPolicyURL = URL(string: "https://s655liu.github.io/Lemma/privacy.html")!
    private static let supportURL = URL(string: "https://s655liu.github.io/Lemma/support.html")!

    private var prefs: UserPreferences { store.state.preferences }

    private var appVersionLabel: String {
        let shortVersion = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        let buildNumber = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return "\(shortVersion) (\(buildNumber))"
    }

    var body: some View {
        NavigationStack {
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        Color.clear.frame(height: 1).id("settings-top")

                        // Keyguard & Notifications
                        VStack(alignment: .leading, spacing: 14) {
                            Text("Keyguard & Notifications")
                                .font(ChalkFont.body(13, weight: .bold))
                                .foregroundStyle(ChalkPalette.inkSecondary)

                            Toggle(isOn: Binding(
                                get: { prefs.lockscreenEnabled },
                                set: { store.setLockscreenEnabled($0) }
                            )) {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Show problems on Lock Screen")
                                        .font(ChalkFont.body(15, weight: .semibold))
                                        .foregroundStyle(ChalkPalette.inkPrimary)
                                    Text("Display interactive widgets on your phone keyguard.")
                                        .font(ChalkFont.body(12))
                                        .foregroundStyle(ChalkPalette.inkSecondary)
                                }
                            }
                            .tint(ChalkPalette.inkPrimary)

                            Divider().overlay(ChalkPalette.borderSubtle)

                            Toggle(isOn: Binding(
                                get: { prefs.notificationsEnabled },
                                set: { handleNotificationToggle($0) }
                            )) {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Daily problem reminders")
                                        .font(ChalkFont.body(15, weight: .semibold))
                                        .foregroundStyle(ChalkPalette.inkPrimary)
                                    Text("Alert when a fresh problem enters your timeline.")
                                        .font(ChalkFont.body(12))
                                        .foregroundStyle(ChalkPalette.inkSecondary)
                                }
                            }
                            .tint(ChalkPalette.inkPrimary)

                            if prefs.notificationsEnabled {
                                Button {
                                    sendNotificationPreview()
                                } label: {
                                    HStack(spacing: 8) {
                                        Image(systemName: "bell.badge")
                                            .font(.system(size: 13, weight: .semibold))
                                        Text("Send 5-second notification preview")
                                            .font(ChalkFont.body(13, weight: .semibold))
                                        Spacer()
                                        Text("Test")
                                            .font(ChalkFont.mono(11, weight: .semibold))
                                            .foregroundStyle(ChalkPalette.accentInk)
                                    }
                                    .foregroundStyle(ChalkPalette.inkPrimary)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 10)
                                    .background(ChalkPalette.surfaceCanvas)
                                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                                            .stroke(ChalkPalette.borderSubtle, lineWidth: 1)
                                    )
                                }
                                .buttonStyle(.plain)
                            }

                            if let note = notificationStatusNote {
                                Text(note)
                                    .font(ChalkFont.body(12))
                                    .foregroundStyle(ChalkPalette.accentInk)
                            }

                            Divider().overlay(ChalkPalette.borderSubtle)

                            Toggle(isOn: Binding(
                                get: { prefs.quietHoursEnabled },
                                set: { store.setQuietHoursEnabled($0) }
                            )) {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Quiet Hours (22:00 – 07:00)")
                                        .font(ChalkFont.body(15, weight: .semibold))
                                        .foregroundStyle(ChalkPalette.inkPrimary)
                                    Text("Pause lock screen widget updates overnight.")
                                        .font(ChalkFont.body(12))
                                        .foregroundStyle(ChalkPalette.inkSecondary)
                                }
                            }
                            .tint(ChalkPalette.inkPrimary)
                        }
                        .chalkCard()

                        // Curriculum & Cadence
                        VStack(alignment: .leading, spacing: 16) {
                            Text("Curriculum & Cadence")
                                .font(ChalkFont.body(13, weight: .bold))
                                .foregroundStyle(ChalkPalette.inkSecondary)

                            VStack(alignment: .leading, spacing: 6) {
                                Text("Education level")
                                    .font(ChalkFont.body(14, weight: .semibold))
                                    .foregroundStyle(ChalkPalette.inkPrimary)

                                Picker("Education level", selection: Binding(
                                    get: { prefs.level },
                                    set: { store.setLevel($0) }
                                )) {
                                    ForEach(EducationLevel.allCases) { level in
                                        Text(level.title).tag(level)
                                    }
                                }
                                .pickerStyle(.menu)
                                .tint(ChalkPalette.inkPrimary)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(ChalkPalette.surfaceCanvas)
                                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                                        .stroke(ChalkPalette.borderSubtle, lineWidth: 1)
                                )
                            }

                            VStack(alignment: .leading, spacing: 6) {
                                Text("Curriculum track")
                                    .font(ChalkFont.body(14, weight: .semibold))
                                    .foregroundStyle(ChalkPalette.inkPrimary)

                                Picker("Curriculum track", selection: Binding(
                                    get: { prefs.category },
                                    set: { store.setCategory($0) }
                                )) {
                                    ForEach(prefs.level.categories, id: \.self) { category in
                                        Text(category).tag(category)
                                    }
                                }
                                .pickerStyle(.menu)
                                .tint(ChalkPalette.inkPrimary)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(ChalkPalette.surfaceCanvas)
                                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                                        .stroke(ChalkPalette.borderSubtle, lineWidth: 1)
                                )
                            }

                            VStack(alignment: .leading, spacing: 8) {
                                Text("Focus topics")
                                    .font(ChalkFont.body(14, weight: .semibold))
                                    .foregroundStyle(ChalkPalette.inkPrimary)
                                Text("Queued problems are filtered to your selected topics.")
                                    .font(ChalkFont.body(12))
                                    .foregroundStyle(ChalkPalette.inkSecondary)

                                let trackSubjects = EducationLevel.subjects(for: prefs.category)
                                let activeSet = Set(prefs.subjects.filter { trackSubjects.contains($0) })
                                VStack(spacing: 8) {
                                    ForEach(trackSubjects, id: \.self) { subject in
                                        let isOn = activeSet.isEmpty ? true : activeSet.contains(subject)
                                        Button {
                                            store.toggleSubject(subject)
                                        } label: {
                                            HStack(spacing: 10) {
                                                Image(systemName: isOn ? "checkmark.square.fill" : "square")
                                                    .font(.system(size: 15, weight: .semibold))
                                                    .foregroundStyle(isOn ? ChalkPalette.accent : ChalkPalette.inkMuted)
                                                Text(subject)
                                                    .font(ChalkFont.body(14, weight: .medium))
                                                    .foregroundStyle(ChalkPalette.inkPrimary)
                                                Spacer()
                                            }
                                            .padding(.horizontal, 12)
                                            .padding(.vertical, 10)
                                            .background(isOn ? ChalkPalette.surfaceElevated : ChalkPalette.surfaceCanvas)
                                            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                                    .stroke(isOn ? ChalkPalette.inkPrimary : ChalkPalette.borderSubtle, lineWidth: isOn ? 1.2 : 1)
                                            )
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                            }

                            VStack(alignment: .leading, spacing: 8) {
                                Text("Refresh cadence")
                                    .font(ChalkFont.body(14, weight: .semibold))
                                    .foregroundStyle(ChalkPalette.inkPrimary)
                                Text("Minimum 3 hours to stay within iOS WidgetKit battery budget.")
                                    .font(ChalkFont.body(12))
                                    .foregroundStyle(ChalkPalette.inkSecondary)

                                HStack(spacing: 6) {
                                    ForEach(UserPreferences.allowedCadences, id: \.self) { hours in
                                        let active = prefs.refreshIntervalHours == hours
                                        Button("\(hours)h") {
                                            store.setRefreshInterval(hours: hours)
                                        }
                                        .font(ChalkFont.mono(13, weight: .semibold))
                                        .foregroundStyle(active ? ChalkPalette.surfaceElevated : ChalkPalette.inkSecondary)
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 9)
                                        .background(active ? ChalkPalette.inkPrimary : ChalkPalette.surfaceCanvas)
                                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                                        .buttonStyle(.plain)
                                    }
                                }
                                .padding(4)
                                .background(ChalkPalette.surfaceRecessed)
                                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                            }
                        }
                        .chalkCard()

                        // About, Legal & Reset
                        VStack(alignment: .leading, spacing: 14) {
                            Text("About & Legal")
                                .font(ChalkFont.body(13, weight: .bold))
                                .foregroundStyle(ChalkPalette.inkSecondary)

                            Link(destination: Self.privacyPolicyURL) {
                                HStack {
                                    Text("Privacy Policy")
                                        .font(ChalkFont.body(14, weight: .medium))
                                        .foregroundStyle(ChalkPalette.inkPrimary)
                                    Spacer()
                                    Image(systemName: "arrow.up.right")
                                        .font(.system(size: 12, weight: .semibold))
                                        .foregroundStyle(ChalkPalette.inkMuted)
                                }
                                .padding(.vertical, 2)
                            }

                            Divider().overlay(ChalkPalette.borderSubtle)

                            Link(destination: Self.supportURL) {
                                HStack {
                                    Text("Support & FAQ")
                                        .font(ChalkFont.body(14, weight: .medium))
                                        .foregroundStyle(ChalkPalette.inkPrimary)
                                    Spacer()
                                    Image(systemName: "arrow.up.right")
                                        .font(.system(size: 12, weight: .semibold))
                                        .foregroundStyle(ChalkPalette.inkMuted)
                                }
                                .padding(.vertical, 2)
                            }

                            Divider().overlay(ChalkPalette.borderSubtle)

                            HStack {
                                Text("Queued Problems")
                                    .font(ChalkFont.body(14))
                                    .foregroundStyle(ChalkPalette.inkSecondary)
                                Spacer()
                                Text("\(store.state.queue.count) items")
                                    .font(ChalkFont.mono(13, weight: .semibold))
                                    .foregroundStyle(ChalkPalette.inkPrimary)
                            }

                            HStack {
                                Text("Version")
                                    .font(ChalkFont.body(14))
                                    .foregroundStyle(ChalkPalette.inkSecondary)
                                Spacer()
                                Text(appVersionLabel)
                                    .font(ChalkFont.mono(13))
                                    .foregroundStyle(ChalkPalette.inkMuted)
                            }

                            Divider().overlay(ChalkPalette.borderSubtle)

                            HoldToConfirmButton(
                                label: "Hold to restart 4-step setup",
                                holdingLabel: "Restarting setup…",
                                systemImage: "arrow.counterclockwise"
                            ) {
                                store.restartOnboarding()
                            }
                        }
                        .chalkCard()
                    }
                    .padding(.horizontal, 18)
                    .padding(.vertical, 16)
                    .frame(maxWidth: 720)
                    .frame(maxWidth: .infinity)
                }
                .background(ChalkPalette.surfaceCanvas)
                .onChange(of: scrollToTopToken) { _, _ in
                    withAnimation(.easeOut(duration: 0.25)) {
                        proxy.scrollTo("settings-top", anchor: .top)
                    }
                }
                .onChange(of: store.state.queue.first?.id) { _, _ in
                    if prefs.notificationsEnabled {
                        scheduleDailyReminder()
                    }
                }
            }
            .navigationTitle("Settings")
        }
    }

    /// Just-in-time notification authorization requested only when user explicitly enables reminders.
    private func handleNotificationToggle(_ enable: Bool) {
        if !enable {
            store.setNotificationsEnabled(false)
            UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
            notificationStatusNote = nil
            return
        }

        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
            Task { @MainActor in
                if granted {
                    store.setNotificationsEnabled(true)
                    notificationStatusNote = "Daily reminders enabled."
                    scheduleDailyReminder()
                } else {
                    store.setNotificationsEnabled(false)
                    notificationStatusNote = "Enable notifications in iOS Settings to receive reminders."
                }
            }
        }
    }

    @MainActor
    private func scheduleDailyReminder() {
        NotificationScheduler.shared.scheduleDailyProblemNotification(state: store.state)
    }

    @MainActor
    private func sendNotificationPreview() {
        NotificationScheduler.shared.schedulePreviewNotification(state: store.state, delaySeconds: 5)
        notificationStatusNote = "Preview scheduled — lock your phone or wait 5 seconds."
    }
}
