// ProblemRepository.swift
// Loads bundled JSON problem banks (SAT, IB, AP Calculus, University, Competitions),
// wires onboarding focus-topic filtering, and provides Foundations procedural drills.

import Foundation

enum ProblemRepository {
    private static let bundledBankFiles = [
        "sat_math",
        "ib_math",
        "ap_calculus",
        "uni_math",
        "competition_math"
    ]

    /// Loads all bundled JSON problem files from the active bundle (works in both App and Widget targets).
    static func loadAllStaticProblems(bundle: Bundle = .main) -> [MathProblem] {
        var collected: [MathProblem] = []
        let decoder = JSONDecoder()

        for fileName in bundledBankFiles {
            guard let url = bundle.url(forResource: fileName, withExtension: "json"),
                  let data = try? Data(contentsOf: url),
                  let items = try? decoder.decode([MathProblem].self, from: data) else {
                continue
            }
            collected.append(contentsOf: items)
        }

        return collected.isEmpty ? fallbackSampleProblems() : collected
    }

    /// Maps granular problem subjects (e.g., IB Math AA/AI subtopics or legacy SAT geometry labels)
    /// to their canonical onboarding focus topic so subject filtering always matches reliably.
    static func canonicalFocusTopic(for subject: String, category: String) -> String {
        if category == "SAT/ACT Prep" {
            if subject == "Geometry & Lines" || subject == "Coordinate Geometry" {
                return "Geometry & Trigonometry"
            }
            return subject
        }

        if category == "IB Math (AA/AI)" {
            let lower = subject.lowercased()
            if lower.contains("vector") || lower.contains("complex") || lower.contains("matric") || lower.contains("determinant") {
                return "Vectors & Complex Numbers"
            }
            if lower.contains("calculus") || lower.contains("optimization") || lower.contains("differential") {
                return "Calculus & Optimization"
            }
            if lower.contains("trig") || lower.contains("probab") || lower.contains("stat")
                || lower.contains("random variable") || lower.contains("sector") || lower.contains("circular") {
                return "Trigonometry & Probability"
            }
            return "Algebra & Logarithms"
        }

        return subject
    }

    /// Returns true if `problem` matches at least one of the user's selected focus topics.
    static func matchesSubjects(_ problem: MathProblem, selectedSubjects: [String], category: String) -> Bool {
        guard !selectedSubjects.isEmpty else { return true }
        let selectedSet = Set(selectedSubjects.map { $0.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() })
        let direct = problem.subject.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if selectedSet.contains(direct) {
            return true
        }
        let canonical = canonicalFocusTopic(for: problem.subject, category: category)
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
        return selectedSet.contains(canonical)
    }

    /// Generates a deduplicated queue for the selected level, category, and focus topics.
    static func generateQueue(
        level: EducationLevel,
        category: String,
        subjects: [String] = [],
        count: Int = 10,
        bundle: Bundle = .main
    ) -> [MathProblem] {
        let allStatic = loadAllStaticProblems(bundle: bundle)
        let normalizedCategory = category == "IB Math" ? "IB Math (AA/AI)" : category

        let categoryMatches = allStatic.filter { problem in
            if normalizedCategory == "IB Math (AA/AI)" {
                return problem.category == "IB Math (AA/AI)" || problem.category == "IB Math"
            }
            return problem.category == normalizedCategory
        }

        if !categoryMatches.isEmpty {
            let subjectFiltered = subjects.isEmpty
                ? categoryMatches
                : categoryMatches.filter { matchesSubjects($0, selectedSubjects: subjects, category: normalizedCategory) }

            let pool = subjectFiltered.isEmpty ? categoryMatches : subjectFiltered
            var shuffled = pool.shuffled()

            // Guarantee at least one diagram question appears in the generated queue when available
            let slice = shuffled.prefix(count)
            if !slice.contains(where: { $0.hasVisualDiagram }),
               let diagramIdx = shuffled.firstIndex(where: { $0.hasVisualDiagram }),
               count > 1 {
                let insertAt = min(2, shuffled.count - 1)
                shuffled.swapAt(insertAt, diagramIdx)
            }

            let stamp = Int(Date().timeIntervalSince1970)
            return (0..<count).map { idx in
                let base = shuffled[idx % shuffled.count]
                return MathProblem(
                    id: "\(base.id)_\(stamp)_\(idx)",
                    level: base.level,
                    category: base.category,
                    subject: base.subject,
                    difficulty: base.difficulty,
                    prompt: base.prompt,
                    shortPrompt: base.shortPrompt,
                    options: base.options,
                    correctIndex: base.correctIndex,
                    correctAnswer: base.correctAnswer,
                    acceptableAnswers: base.acceptableAnswers,
                    explanation: base.explanation,
                    hasDiagram: base.hasDiagram,
                    diagramSvg: base.diagramSvg,
                    diagram: base.diagram
                )
            }
        }

        // Procedural drills for Foundations (subject-aware) or any unpopulated custom category
        return (0..<count).map { idx in
            switch level {
            case .foundations:
                return generateMentalMath(category: normalizedCategory, subjects: subjects, salt: idx)
            case .highschool, .university:
                return generateProceduralLinearEquation(level: level, category: normalizedCategory, salt: idx)
            }
        }
    }

    private static func gcd(_ a: Int, _ b: Int) -> Int {
        b == 0 ? a : gcd(b, a % b)
    }

    private static func makeShuffledOptions(correct: String, distractors: [String]) -> ([String], Int) {
        var unique: [String] = []
        for candidate in distractors where candidate != correct && !unique.contains(candidate) {
            unique.append(candidate)
        }
        var fallbackStep = 1
        while unique.count < 3 {
            let fallback: String
            if let numeric = Int(correct) {
                fallback = String(numeric + fallbackStep * 3)
            } else {
                fallback = "\(correct) (\(fallbackStep))"
            }
            fallbackStep += 1
            if fallback != correct && !unique.contains(fallback) {
                unique.append(fallback)
            }
        }
        var options = [correct] + Array(unique.prefix(3))
        options.shuffle()
        let correctIndex = options.firstIndex(of: correct) ?? 0
        return (options, correctIndex)
    }

    private static func resolveFoundationsKinds(category: String, subjects: [String]) -> [String] {
        let subjectMap: [String: String] = [
            "Speed Addition": "addition",
            "Multiplication Drills": "multiplication",
            "Arithmetic Shortcuts": "shortcut",
            "Quick % Calculations": "percentage",
            "Ratio & Proportions": "ratio",
            "Fraction Simplification": "fraction",
            "Equivalent Fractions": "equiv_fraction"
        ]

        let matched = subjects.compactMap { subjectMap[$0] }
        if !matched.isEmpty {
            return matched
        }

        switch category {
        case "Percentages":
            return ["percentage", "ratio"]
        case "Fractions":
            return ["fraction", "equiv_fraction"]
        default:
            return ["addition", "multiplication", "shortcut"]
        }
    }

    private static func generateMentalMath(category: String, subjects: [String], salt: Int) -> MathProblem {
        let kinds = resolveFoundationsKinds(category: category, subjects: subjects)
        let kind = kinds[salt % kinds.count]
        let stamp = Int(Date().timeIntervalSince1970)

        switch kind {
        case "addition":
            let a = Int.random(in: 15...89)
            let b = Int.random(in: 14...95)
            let ans = a + b
            let (options, idx) = makeShuffledOptions(
                correct: "\(ans)",
                distractors: ["\(ans + 10)", "\(ans - 10)", "\(ans + 2)", "\(ans - 2)"]
            )
            return MathProblem(
                id: "mental_add_\(stamp)_\(salt)",
                level: "foundations",
                category: "Mental Math",
                subject: "Speed Addition",
                prompt: "Solve: \(a) + \(b)",
                shortPrompt: "\(a) + \(b) = ?",
                options: options,
                correctIndex: idx,
                correctAnswer: "\(ans)",
                acceptableAnswers: ["\(ans)"],
                explanation: "\(a) + \(b) = \(ans).",
                hasDiagram: false,
                diagramSvg: nil
            )

        case "multiplication":
            let a = Int.random(in: 6...15)
            let b = Int.random(in: 7...19)
            let ans = a * b
            let (options, idx) = makeShuffledOptions(
                correct: "\(ans)",
                distractors: ["\(ans + a)", "\(ans - b)", "\(ans + 10)", "\(ans - 10)"]
            )
            return MathProblem(
                id: "mental_mul_\(stamp)_\(salt)",
                level: "foundations",
                category: "Mental Math",
                subject: "Multiplication Drills",
                prompt: "Evaluate: \(a) × \(b)",
                shortPrompt: "\(a) × \(b) = ?",
                options: options,
                correctIndex: idx,
                correctAnswer: "\(ans)",
                acceptableAnswers: ["\(ans)"],
                explanation: "\(a) × \(b) = \(ans).",
                hasDiagram: false,
                diagramSvg: nil
            )

        case "shortcut":
            let variant = Int.random(in: 0...2)
            if variant == 0 {
                // Multiply by 25: (n / 4) * 100
                let k = Int.random(in: 4...19)
                let n = k * 4
                let ans = k * 100
                let (options, idx) = makeShuffledOptions(
                    correct: "\(ans)",
                    distractors: ["\(ans + 25)", "\(ans - 25)", "\(ans + 100)", "\(max(25, ans - 100))"]
                )
                return MathProblem(
                    id: "mental_short_\(stamp)_\(salt)",
                    level: "foundations",
                    category: "Mental Math",
                    subject: "Arithmetic Shortcuts",
                    prompt: "Use the ×25 shortcut: \(n) × 25",
                    shortPrompt: "\(n) × 25 = ?",
                    options: options,
                    correctIndex: idx,
                    correctAnswer: "\(ans)",
                    acceptableAnswers: ["\(ans)"],
                    explanation: "Divide by 4 and multiply by 100: (\(n)/4) × 100 = \(k) × 100 = \(ans).",
                    hasDiagram: false,
                    diagramSvg: nil
                )
            } else if variant == 1 {
                // Square ending in 5: (10t + 5)^2 = t(t+1)*100 + 25
                let t = Int.random(in: 2...9)
                let n = t * 10 + 5
                let ans = n * n
                let (options, idx) = makeShuffledOptions(
                    correct: "\(ans)",
                    distractors: ["\(ans + 100)", "\(ans - 100)", "\(t * t * 100 + 25)", "\(ans + 50)"]
                )
                return MathProblem(
                    id: "mental_short_\(stamp)_\(salt)",
                    level: "foundations",
                    category: "Mental Math",
                    subject: "Arithmetic Shortcuts",
                    prompt: "Compute mentally: \(n)²",
                    shortPrompt: "\(n)² = ?",
                    options: options,
                    correctIndex: idx,
                    correctAnswer: "\(ans)",
                    acceptableAnswers: ["\(ans)"],
                    explanation: "For numbers ending in 5, compute \(t) × \(t + 1) = \(t * (t + 1)) and append 25 ⟹ \(ans).",
                    hasDiagram: false,
                    diagramSvg: nil
                )
            } else {
                // Multiply by 99: n*100 - n
                let n = Int.random(in: 12...48)
                let ans = n * 99
                let (options, idx) = makeShuffledOptions(
                    correct: "\(ans)",
                    distractors: ["\(n * 100 - n + 10)", "\(n * 100 - n - 10)", "\(n * 100 + n)", "\(ans + 1)"]
                )
                return MathProblem(
                    id: "mental_short_\(stamp)_\(salt)",
                    level: "foundations",
                    category: "Mental Math",
                    subject: "Arithmetic Shortcuts",
                    prompt: "Use the ×99 shortcut: \(n) × 99",
                    shortPrompt: "\(n) × 99 = ?",
                    options: options,
                    correctIndex: idx,
                    correctAnswer: "\(ans)",
                    acceptableAnswers: ["\(ans)"],
                    explanation: "\(n) × (100 - 1) = \(n * 100) - \(n) = \(ans).",
                    hasDiagram: false,
                    diagramSvg: nil
                )
            }

        case "percentage":
            let pct = [10, 15, 20, 25, 50].randomElement() ?? 20
            let val = Int.random(in: 4...24) * (pct == 15 ? 20 : 10)
            let ans = (pct * val) / 100
            let (options, idx) = makeShuffledOptions(
                correct: "\(ans)",
                distractors: ["\(ans + val / 20)", "\(ans * 2)", "\(max(1, ans - 5))"]
            )
            return MathProblem(
                id: "mental_pct_\(stamp)_\(salt)",
                level: "foundations",
                category: "Percentages",
                subject: "Quick % Calculations",
                prompt: "What is \(pct)% of \(val)?",
                shortPrompt: "\(pct)% of \(val) = ?",
                options: options,
                correctIndex: idx,
                correctAnswer: "\(ans)",
                acceptableAnswers: ["\(ans)"],
                explanation: "\(pct)% of \(val) = (\(pct)/100) × \(val) = \(ans).",
                hasDiagram: false,
                diagramSvg: nil
            )

        case "ratio":
            let a = Int.random(in: 2...7)
            let b = Int.random(in: 3...9)
            let k = Int.random(in: 2...6)
            let c = a * k
            let ans = b * k
            let (options, idx) = makeShuffledOptions(
                correct: "\(ans)",
                distractors: ["\(ans + b)", "\(max(1, ans - b))", "\(ans + k)", "\(a * b)"]
            )
            return MathProblem(
                id: "mental_ratio_\(stamp)_\(salt)",
                level: "foundations",
                category: "Percentages",
                subject: "Ratio & Proportions",
                prompt: "Solve the proportion: \(a) : \(b) = \(c) : x. What is x?",
                shortPrompt: "\(a) : \(b) = \(c) : x, x = ?",
                options: options,
                correctIndex: idx,
                correctAnswer: "\(ans)",
                acceptableAnswers: ["\(ans)", "x=\(ans)"],
                explanation: "Scale factor is \(c)/\(a) = \(k), so x = \(b) × \(k) = \(ans).",
                hasDiagram: false,
                diagramSvg: nil
            )

        case "equiv_fraction":
            var n = Int.random(in: 2...6)
            var d = Int.random(in: (n + 1)...9)
            let div = gcd(n, d)
            n /= div
            d /= div
            let mult = Int.random(in: 2...6)
            let targetDen = d * mult
            let ans = n * mult
            let (options, idx) = makeShuffledOptions(
                correct: "\(ans)",
                distractors: ["\(ans + 1)", "\(max(1, ans - 1))", "\(ans + mult)", "\(n + mult)"]
            )
            return MathProblem(
                id: "mental_eqfrac_\(stamp)_\(salt)",
                level: "foundations",
                category: "Fractions",
                subject: "Equivalent Fractions",
                prompt: "Find x so that the fractions are equivalent: \(n)/\(d) = x/\(targetDen)",
                shortPrompt: "\(n)/\(d) = x/\(targetDen), x = ?",
                options: options,
                correctIndex: idx,
                correctAnswer: "\(ans)",
                acceptableAnswers: ["\(ans)", "x=\(ans)"],
                explanation: "Multiply numerator and denominator by \(mult): \(n) × \(mult) = \(ans).",
                hasDiagram: false,
                diagramSvg: nil
            )

        default:
            var n = Int.random(in: 2...6)
            var d = Int.random(in: (n + 1)...9)
            let div = gcd(n, d)
            n /= div
            d /= div
            let mult = Int.random(in: 2...4)
            let rawFrac = "\(n * mult)/\(d * mult)"
            let ans = "\(n)/\(d)"
            let (options, idx) = makeShuffledOptions(
                correct: ans,
                distractors: ["\(n + 1)/\(d)", "\(n)/\(d + 1)", "\(n * 2)/\(d + 1)"]
            )
            return MathProblem(
                id: "mental_frac_\(stamp)_\(salt)",
                level: "foundations",
                category: "Fractions",
                subject: "Fraction Simplification",
                prompt: "Simplify the fraction: \(rawFrac)",
                shortPrompt: "Simplify \(rawFrac)",
                options: options,
                correctIndex: idx,
                correctAnswer: ans,
                acceptableAnswers: [ans],
                explanation: "Divide numerator and denominator by \(mult) to get \(ans).",
                hasDiagram: false,
                diagramSvg: nil
            )
        }
    }

    private static func generateProceduralLinearEquation(
        level: EducationLevel,
        category: String,
        salt: Int
    ) -> MathProblem {
        let a = Int.random(in: 2...7)
        let b = Int.random(in: 3...15)
        let x = Int.random(in: 2...9)
        let c = a * x + b
        let stamp = Int(Date().timeIntervalSince1970)
        let (options, idx) = makeShuffledOptions(
            correct: "\(x)",
            distractors: ["\(x + 1)", "\(x - 1)", "\(x + 2)", "\(a + b)"]
        )

        return MathProblem(
            id: "proc_lin_\(stamp)_\(salt)",
            level: level.rawValue,
            category: category,
            subject: "Equations",
            prompt: "If \(a)x + \(b) = \(c), what is the value of x?",
            shortPrompt: "\(a)x + \(b) = \(c), x = ?",
            options: options,
            correctIndex: idx,
            correctAnswer: "\(x)",
            acceptableAnswers: ["\(x)", "x=\(x)"],
            explanation: "\(a)x = \(c) - \(b) = \(c - b) ⟹ x = \(x).",
            hasDiagram: false,
            diagramSvg: nil
        )
    }

    /// Minimal built-in fallback if JSON files aren't copied into a custom test bundle.
    private static func fallbackSampleProblems() -> [MathProblem] {
        [
            MathProblem(
                id: "sat_001",
                level: "highschool",
                category: "SAT/ACT Prep",
                subject: "Heart of Algebra",
                prompt: "If 4(x - 3) = 28, what is the value of x + 5?",
                shortPrompt: "4(x - 3) = 28, x + 5 = ?",
                options: ["10", "15", "12", "14"],
                correctIndex: 1,
                correctAnswer: "15",
                acceptableAnswers: ["15"],
                explanation: "4(x - 3) = 28 ⟹ x - 3 = 7 ⟹ x = 10. Therefore x + 5 = 15.",
                hasDiagram: false,
                diagramSvg: nil
            ),
            MathProblem(
                id: "comp_hs_001",
                level: "highschool",
                category: "High School Competition (AMC/AIME)",
                subject: "Geometry & Triangles",
                prompt: "In right triangle ABC shown below, ∠C = 90°, AC = 6, and BC = 8. What is the length of hypotenuse AB?",
                shortPrompt: "Right △ABC: AC=6, BC=8. AB = ?",
                options: ["9", "10", "12", "14"],
                correctIndex: 1,
                correctAnswer: "10",
                acceptableAnswers: ["10"],
                explanation: "By the Pythagorean Theorem: AB² = 6² + 8² = 100 ⟹ AB = 10.",
                hasDiagram: true,
                diagramSvg: nil
            ),
            MathProblem(
                id: "ib_001",
                level: "highschool",
                category: "IB Math (AA/AI)",
                subject: "Algebra & Logarithms",
                prompt: "Solve for x: e^(2x) - 5e^x + 6 = 0. Give the smallest value of x.",
                shortPrompt: "e^(2x) - 5e^x + 6 = 0, min x = ?",
                options: nil,
                correctIndex: nil,
                correctAnswer: "ln(2)",
                acceptableAnswers: ["ln(2)", "ln 2", "0.693", "0.69"],
                explanation: "Let u = e^x. Then (u - 2)(u - 3) = 0 ⟹ e^x = 2 or 3. Smallest x = ln(2).",
                hasDiagram: false,
                diagramSvg: nil
            )
        ]
    }
}
