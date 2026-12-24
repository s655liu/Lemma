// MistakeBankView.swift
// Searchable, category-filterable Mistake Bank with Mark Mastered & Hold-to-Confirm clear all.

import SwiftUI

struct MistakeBankView: View {
    @EnvironmentObject private var store: AppGroupStore
    let scrollToTopToken: Int
    let onGoToPractice: () -> Void

    @State private var searchText: String = ""
    @State private var selectedCategory: String = "All"

    private var mistakes: [MistakeEntry] { store.state.mistakeBank }

    private var categories: [String] {
        let unique = Array(Set(mistakes.map { $0.category })).sorted()
        return ["All"] + unique
    }

    private var filteredMistakes: [MistakeEntry] {
        mistakes.filter { item in
            let matchesCategory = selectedCategory == "All" || item.category == selectedCategory
            let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            let matchesQuery = q.isEmpty
                || item.prompt.lowercased().contains(q)
                || item.correctAnswer.lowercased().contains(q)
                || item.category.lowercased().contains(q)
            return matchesCategory && matchesQuery
        }
    }

    var body: some View {
        NavigationStack {
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        Color.clear.frame(height: 1).id("mistakes-top")

                        if !mistakes.isEmpty {
                            // Category filter chips
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 8) {
                                    ForEach(categories, id: \.self) { category in
                                        let active = selectedCategory == category
                                        Button(category) {
                                            selectedCategory = category
                                        }
                                        .font(ChalkFont.body(13, weight: active ? .semibold : .medium))
                                        .foregroundStyle(active ? ChalkPalette.surfaceElevated : ChalkPalette.inkSecondary)
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 7)
                                        .background(active ? ChalkPalette.inkPrimary : ChalkPalette.surfaceElevated)
                                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                                .stroke(active ? ChalkPalette.inkPrimary : ChalkPalette.borderSubtle, lineWidth: 1)
                                        )
                                        .buttonStyle(.plain)
                                    }
                                }
                            }
                        }

                        if mistakes.isEmpty {
                            VStack(alignment: .leading, spacing: 10) {
                                Image(systemName: "checkmark.seal")
                                    .font(.system(size: 24, weight: .medium))
                                    .foregroundStyle(ChalkPalette.stateCorrect)
                                Text("Review queue is clear")
                                    .font(ChalkFont.heading(18))
                                    .foregroundStyle(ChalkPalette.inkPrimary)
                                Text("Missed problems from your lock screen or practice sessions will be logged here for focused review.")
                                    .font(ChalkFont.body(14))
                                    .foregroundStyle(ChalkPalette.inkSecondary)

                                Button("Open Practice Drills") {
                                    onGoToPractice()
                                }
                                .buttonStyle(ChalkPrimaryButtonStyle())
                                .padding(.top, 6)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .chalkCard(padding: 22)
                        } else if filteredMistakes.isEmpty {
                            VStack(alignment: .leading, spacing: 6) {
                                Text("No matching mistakes")
                                    .font(ChalkFont.heading(17))
                                    .foregroundStyle(ChalkPalette.inkPrimary)
                                Text("Try clearing your search term or selecting All tracks.")
                                    .font(ChalkFont.body(14))
                                    .foregroundStyle(ChalkPalette.inkSecondary)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .chalkCard(padding: 20)
                        } else {
                            VStack(spacing: 14) {
                                ForEach(filteredMistakes) { item in
                                    mistakeCard(item)
                                }
                            }

                            HoldToConfirmButton(
                                label: "Hold to clear all mistakes",
                                holdingLabel: "Clearing mistake bank…",
                                systemImage: "trash"
                            ) {
                                store.clearAllMistakes()
                            }
                            .padding(.top, 4)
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
                        proxy.scrollTo("mistakes-top", anchor: .top)
                    }
                }
            }
            .navigationTitle("Mistake Bank")
            .searchable(text: $searchText, prompt: "Search problems or answers")
        }
    }

    private func mistakeCard(_ item: MistakeEntry) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(item.category)
                    .font(ChalkFont.body(12, weight: .semibold))
                    .foregroundStyle(ChalkPalette.inkSecondary)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(ChalkPalette.surfaceRecessed)
                    .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))

                Spacer()

                Button {
                    withAnimation(.easeOut(duration: 0.2)) {
                        store.markMistakeMastered(id: item.id)
                    }
                } label: {
                    Label("Mark mastered", systemImage: "checkmark")
                        .font(ChalkFont.body(12, weight: .semibold))
                        .foregroundStyle(ChalkPalette.stateCorrect)
                }
                .buttonStyle(.plain)
            }

            MathRichText(text: item.prompt, size: 16, weight: .semibold)
                .foregroundStyle(ChalkPalette.inkPrimary)
                .fixedSize(horizontal: false, vertical: true)

            HStack(spacing: 20) {
                HStack(spacing: 6) {
                    Text("Submitted")
                        .font(ChalkFont.body(12))
                        .foregroundStyle(ChalkPalette.inkMuted)
                    MathRichText(text: item.userAnswer, size: 13, weight: .medium, design: .monospaced)
                        .strikethrough()
                        .foregroundStyle(ChalkPalette.stateIncorrect)
                }

                HStack(spacing: 6) {
                    Text("Correct")
                        .font(ChalkFont.body(12))
                        .foregroundStyle(ChalkPalette.inkMuted)
                    MathRichText(text: item.correctAnswer, size: 13, weight: .semibold, design: .monospaced)
                        .foregroundStyle(ChalkPalette.stateCorrect)
                }
            }

            MathRichText(text: item.explanation, size: 13, weight: .regular)
                .foregroundStyle(ChalkPalette.inkSecondary)
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(ChalkPalette.surfaceCanvas)
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .stroke(ChalkPalette.borderSubtle, lineWidth: 1)
                )
        }
        .chalkCard(padding: 18)
    }
}
