// MathModels.swift
// Shared Codable domain models for Lemma iOS App and WidgetKit Extension.

import Foundation

enum EducationLevel: String, Codable, CaseIterable, Identifiable {
    case foundations
    case highschool
    case university

    var id: String { rawValue }

    var title: String {
        switch self {
        case .foundations: return "Foundations & Drills"
        case .highschool: return "High School & Exams"
        case .university: return "University & Higher Math"
        }
    }

    var tag: String {
        switch self {
        case .foundations: return "Core Speed"
        case .highschool: return "Default"
        case .university: return "Advanced"
        }
    }

    var summary: String {
        switch self {
        case .foundations:
            return "Mental math drills, percentages, fractions, and arithmetic shortcuts."
        case .highschool:
            return "SAT/ACT prep, IB Math (AA/AI), AP Calculus, and AMC/AIME competitions."
        case .university:
            return "Calculus, Linear Algebra, Discrete Math, and Putnam/IMC competition tracks."
        }
    }

    var categories: [String] {
        switch self {
        case .foundations:
            return ["Mental Math", "Percentages", "Fractions"]
        case .highschool:
            return [
                "SAT/ACT Prep",
                "IB Math (AA/AI)",
                "AP Calculus",
                "High School Competition (AMC/AIME)"
            ]
        case .university:
            return [
                "University Calculus",
                "Linear Algebra",
                "Discrete Math",
                "University Competition (Putnam/IMC)"
            ]
        }
    }

    static func subjects(for category: String) -> [String] {
        switch category {
        case "Mental Math":
            return ["Speed Addition", "Multiplication Drills", "Arithmetic Shortcuts"]
        case "Percentages":
            return ["Quick % Calculations", "Ratio & Proportions"]
        case "Fractions":
            return ["Fraction Simplification", "Equivalent Fractions"]
        case "SAT/ACT Prep":
            return [
                "Heart of Algebra",
                "Passport to Advanced Math",
                "Problem Solving & Data Analysis",
                "Geometry & Trigonometry"
            ]
        case "IB Math (AA/AI)":
            return [
                "Algebra & Logarithms",
                "Calculus & Optimization",
                "Vectors & Complex Numbers",
                "Trigonometry & Probability"
            ]
        case "AP Calculus":
            return ["Basic Derivatives", "Limits & Continuity", "Fundamental Theorem"]
        case "High School Competition (AMC/AIME)":
            return ["Geometry & Triangles", "Combinatorics & Number Theory", "Advanced Inequalities"]
        case "University Calculus":
            return ["Integration Techniques", "Partial Derivatives", "Series & Sequences"]
        case "Linear Algebra":
            return ["Matrices & Determinants", "Vector Dot Products", "Eigenvalues"]
        case "Discrete Math":
            return ["Boolean Logic", "Set Theory", "Combinatorics"]
        case "University Competition (Putnam/IMC)":
            return ["Abstract Algebra & Matrices", "Coordinate Geometry & Conics", "Complex Analysis & Series"]
        default:
            return ["General Practice"]
        }
    }
}

struct DiagramSpec: Codable, Equatable {
    let type: String
    let alt: String?
    let legA: String?
    let legB: String?
    let hypotenuse: String?
    let vertices: [String]?
    let radius: String?
    let angleDeg: Double?
    let angleLabel: String?
    let knownAngle: String?
    let unknownLabel: String?
    let xMinLabel: String?
    let xMaxLabel: String?
    let curveLabel: String?
    let lineLabel: String?
    let pointA: String?
    let pointB: String?

    init(
        type: String,
        alt: String? = nil,
        legA: String? = nil,
        legB: String? = nil,
        hypotenuse: String? = nil,
        vertices: [String]? = nil,
        radius: String? = nil,
        angleDeg: Double? = nil,
        angleLabel: String? = nil,
        knownAngle: String? = nil,
        unknownLabel: String? = nil,
        xMinLabel: String? = nil,
        xMaxLabel: String? = nil,
        curveLabel: String? = nil,
        lineLabel: String? = nil,
        pointA: String? = nil,
        pointB: String? = nil
    ) {
        self.type = type
        self.alt = alt
        self.legA = legA
        self.legB = legB
        self.hypotenuse = hypotenuse
        self.vertices = vertices
        self.radius = radius
        self.angleDeg = angleDeg
        self.angleLabel = angleLabel
        self.knownAngle = knownAngle
        self.unknownLabel = unknownLabel
        self.xMinLabel = xMinLabel
        self.xMaxLabel = xMaxLabel
        self.curveLabel = curveLabel
        self.lineLabel = lineLabel
        self.pointA = pointA
        self.pointB = pointB
    }
}

struct MathProblem: Codable, Identifiable, Equatable {
    let id: String
    let level: String
    let category: String
    let subject: String
    let difficulty: Int?
    let prompt: String
    let shortPrompt: String?
    let options: [String]?
    let correctIndex: Int?
    let correctAnswer: String
    let acceptableAnswers: [String]?
    let explanation: String
    let hasDiagram: Bool?
    let diagramSvg: String?
    let diagram: DiagramSpec?

    init(
        id: String,
        level: String,
        category: String,
        subject: String,
        difficulty: Int? = nil,
        prompt: String,
        shortPrompt: String?,
        options: [String]?,
        correctIndex: Int?,
        correctAnswer: String,
        acceptableAnswers: [String]?,
        explanation: String,
        hasDiagram: Bool?,
        diagramSvg: String?,
        diagram: DiagramSpec? = nil
    ) {
        self.id = id
        self.level = level
        self.category = category
        self.subject = subject
        self.difficulty = difficulty
        self.prompt = prompt
        self.shortPrompt = shortPrompt
        self.options = options
        self.correctIndex = correctIndex
        self.correctAnswer = correctAnswer
        self.acceptableAnswers = acceptableAnswers
        self.explanation = explanation
        self.hasDiagram = hasDiagram
        self.diagramSvg = diagramSvg
        self.diagram = diagram
    }

    var isMultipleChoice: Bool {
        if let opts = options, !opts.isEmpty, correctIndex != nil {
            return true
        }
        return false
    }

    var displayShortPrompt: String {
        shortPrompt ?? prompt
    }

    var difficultyLabel: String? {
        switch difficulty {
        case 1: return "Standard"
        case 2: return "Hard"
        case 3: return "Challenge"
        default: return nil
        }
    }

    /// True when the problem relies on a visual figure (routed to Home Screen widgets,
    /// expandable Lock Screen Rich Notifications, and in-app Practice instead of tiny keyguard widgets).
    var hasVisualDiagram: Bool {
        if resolvedDiagramSpec != nil { return true }
        if let svg = diagramSvg, !svg.isEmpty { return true }
        return hasDiagram == true
    }

    /// Resolves structured JSON diagram specs with backward-compatible fallback for legacy IDs.
    var resolvedDiagramSpec: DiagramSpec? {
        if let diagram {
            return diagram
        }
        if id.hasPrefix("comp_hs_001") {
            return DiagramSpec(type: "right_triangle", legA: "6", legB: "8", hypotenuse: "?", vertices: ["A", "B", "C"])
        }
        if id.hasPrefix("comp_uni_002") {
            return DiagramSpec(type: "parabola_line", xMinLabel: "x = -1", xMaxLabel: "x = 2", curveLabel: "y = x²", lineLabel: "y = x + 2")
        }
        return nil
    }
}

struct MistakeEntry: Codable, Identifiable, Equatable {
    let id: String
    let prompt: String
    let userAnswer: String
    let correctAnswer: String
    let explanation: String
    let category: String
    let level: String
    let loggedAt: Date
}

struct UserPreferences: Codable, Equatable {
    var level: EducationLevel = .highschool
    var category: String = "SAT/ACT Prep"
    var subjects: [String] = ["Heart of Algebra"]
    var refreshIntervalHours: Int = 12
    var lockscreenEnabled: Bool = true
    var notificationsEnabled: Bool = false
    var quietHoursEnabled: Bool = true

    static let allowedCadences = [3, 6, 12, 24]
}

struct WidgetFeedbackState: Codable, Equatable {
    let problemId: String
    let selectedIndex: Int?
    let isCorrect: Bool
    let timestamp: Date
}

struct LemmaState: Codable, Equatable {
    var isOnboarded: Bool = false
    var preferences: UserPreferences = UserPreferences()
    var streak: Int = 0
    var solvedCount: Int = 0
    var mistakeBank: [MistakeEntry] = []
    var queue: [MathProblem] = []
    var currentProblemIndex: Int = 0
    var widgetSolutionRevealed: Bool = false
    var lastWidgetFeedback: WidgetFeedbackState? = nil
    var lastRefreshDate: Date = Date()

    var currentProblem: MathProblem? {
        guard !queue.isEmpty else { return nil }
        let safeIndex = max(0, min(currentProblemIndex, queue.count - 1))
        return queue[safeIndex]
    }
}
