// MathEvaluator.swift
// Mathematical equivalence checker + native SwiftUI math typesetter
// Renders true typographic superscripts, subscripts, nested exponents, integral bounds,
// and stacked vertical fractions (numerator over denominator) across App & WidgetKit.

import Foundation
import SwiftUI

enum MathEvaluator {
    /// Checks mathematical equivalence between user input and expected/acceptable answers.
    /// Supports normalized strings, optional variable prefixes (e.g., "x=5"), fractions ("2/6" == "1/3"), and float tolerance.
    static func isEquivalent(
        userInput: String,
        correctAnswer: String,
        acceptableAnswers: [String] = []
    ) -> Bool {
        let cleanUser = normalize(userInput)
        let cleanCorrect = normalize(correctAnswer)
        guard !cleanUser.isEmpty else { return false }

        if cleanUser == cleanCorrect { return true }

        let normalizedAcceptable = acceptableAnswers.map(normalize)
        if normalizedAcceptable.contains(cleanUser) { return true }

        let strippedUser = stripVariablePrefix(cleanUser)
        let strippedCorrect = stripVariablePrefix(cleanCorrect)
        if strippedUser == strippedCorrect { return true }

        if let userVal = parseNumericValue(strippedUser) {
            if let correctVal = parseNumericValue(strippedCorrect), abs(userVal - correctVal) < 0.005 {
                return true
            }
            for candidate in normalizedAcceptable {
                if let candidateVal = parseNumericValue(stripVariablePrefix(candidate)),
                   abs(userVal - candidateVal) < 0.005 {
                    return true
                }
            }
        }

        return false
    }

    static func formatMathText(_ raw: String) -> String {
        raw
    }

    private static func normalize(_ text: String) -> String {
        text
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
            .replacingOccurrences(of: " ", with: "")
            .replacingOccurrences(of: "−", with: "-")
            .replacingOccurrences(of: "–", with: "-")
            .replacingOccurrences(of: "π", with: "pi")
            .replacingOccurrences(of: "×", with: "*")
    }

    private static func stripVariablePrefix(_ text: String) -> String {
        let pattern = #"^[a-z]="#
        if let range = text.range(of: pattern, options: .regularExpression) {
            return String(text[range.upperBound...])
        }
        return text
    }

    private static func parseNumericValue(_ text: String) -> Double? {
        if text.contains("/") {
            let parts = text.split(separator: "/")
            if parts.count == 2,
               let num = Double(parts[0]),
               let den = Double(parts[1]),
               den != 0 {
                return num / den
            }
        }
        return Double(text)
    }
}

// MARK: - Math Inline Tokens (Text Runs + Stacked Vertical Fractions)

enum MathInlineToken: Equatable {
    case text(String)
    case fraction(numerator: String, denominator: String)
}

// MARK: - Native SwiftUI Math Typesetter (Superscripts, Subscripts, Nested Exponents, Integrals, Fractions)

enum MathTypesetter {
    private static let unicodeSuperscripts: [Character: Character] = [
        "⁰": "0", "¹": "1", "²": "2", "³": "3", "⁴": "4",
        "⁵": "5", "⁶": "6", "⁷": "7", "⁸": "8", "⁹": "9",
        "⁺": "+", "⁻": "−", "⁽": "(", "⁾": ")",
        "ⁿ": "n", "ⁱ": "i", "ʳ": "r", "ˣ": "x"
    ]

    private static let unicodeSubscripts: [Character: Character] = [
        "₀": "0", "₁": "1", "₂": "2", "₃": "3", "₄": "4",
        "₅": "5", "₆": "6", "₇": "7", "₈": "8", "₉": "9",
        "₊": "+", "₋": "−", "₍": "(", "₎": ")",
        "ₐ": "a", "ₑ": "e", "ₒ": "o", "ₓ": "x",
        "ₕ": "h", "ₖ": "k", "ₗ": "l", "ₘ": "m",
        "ₙ": "n", "ₚ": "p", "ₛ": "s", "ₜ": "t", "ᵣ": "r"
    ]

    private static let mathFunctionNames: Set<String> = [
        "sin", "cos", "tan", "sec", "csc", "cot", "log", "exp", "sqrt", "det"
    ]

    private static let atomRegex = try? NSRegularExpression(
        pattern: #"^(?:√)?(?:\d+(?:\.\d+)?(?:(?:\^(?:\([^)]+\)|\{[^}]+\}|[a-zA-Z0-9]+)|[⁰¹²³⁴⁵⁶⁷⁸⁹⁺⁻⁽⁾ⁿⁱʳˣ₀₁₂₃₄₅₆₇₈₉₊₋₍₎ₐₑₒₓₕₖₗₘₙₚₛₜᵣ]+)|[a-zπθσμλ](?:\^(?:\([^)]+\)|\{[^}]+\}|[a-zA-Z0-9]+)|[⁰¹²³⁴⁵⁶⁷⁸⁹⁺⁻⁽⁾ⁿⁱʳˣ₀₁₂₃₄₅₆₇₈₉₊₋₍₎ₐₑₒₓₕₖₗₘₙₚₛₜᵣ]+)?)?|[d∂][a-zA-Z](?:[⁰¹²³⁴⁵⁶⁷⁸⁹⁺⁻⁽⁾ⁿⁱʳˣ]+)?|[a-zπθσμλ](?:\^(?:\([^)]+\)|\{[^}]+\}|[a-zA-Z0-9]+)|_(?:\([^)]+\)|\{[^}]+\}|[a-zA-Z0-9]+)|[⁰¹²³⁴⁵⁶⁷⁸⁹⁺⁻⁽⁾ⁿⁱʳˣ₀₁₂₃₄₅₆₇₈₉₊₋₍₎ₐₑₒₓₕₖₗₘₙₚₛₜᵣ]+)?)$"#
    )

    private static let delimiterChars = CharacterSet(charactersIn: " \t\n,;=+−–—<>[]{}():•·×÷⟹⇒/.?")

    /// Splits a math string into inline text tokens and stacked vertical fractions.
    /// Rejects non-math acronyms/prose like `SAT/ACT`, `AA/AI`, `AMC/AIME`, `Putnam/IMC`.
    static func tokenizeFractions(_ raw: String) -> [MathInlineToken] {
        guard raw.contains("/") else { return [.text(raw)] }
        let chars = Array(raw)
        var matches: [(start: Int, end: Int, num: String, den: String)] = []
        var i = 0

        while i < chars.count {
            if chars[i] == "/" {
                var leftEnd = i - 1
                var hadSpaces = false
                while leftEnd >= 0 && chars[leftEnd] == " " {
                    hadSpaces = true
                    leftEnd -= 1
                }
                var rightStart = i + 1
                while rightStart < chars.count && chars[rightStart] == " " {
                    hadSpaces = true
                    rightStart += 1
                }

                if let left = scanLeftOperand(chars: chars, endIdx: leftEnd),
                   let right = scanRightOperand(chars: chars, startIdx: rightStart) {
                    let validSpaced = !hadSpaces
                        || left.grouped
                        || right.grouped
                        || left.raw.contains(where: { $0.isNumber || $0 == "√" })
                        || right.raw.contains(where: { $0.isNumber || $0 == "√" })

                    let prevEnd = matches.last?.end ?? 0
                    if validSpaced && left.start >= prevEnd {
                        let num = left.canUnwrap ? stripOuterParens(left.raw) : left.raw
                        let den = right.canUnwrap ? stripOuterParens(right.raw) : right.raw
                        matches.append((left.start, right.end, num, den))
                        i = right.end
                        continue
                    }
                }
            }
            i += 1
        }

        guard !matches.isEmpty else { return [.text(raw)] }

        var tokens: [MathInlineToken] = []
        var cursor = 0
        for m in matches {
            if m.start > cursor {
                tokens.append(.text(String(chars[cursor..<m.start])))
            }
            tokens.append(.fraction(numerator: m.num, denominator: m.den))
            cursor = m.end
        }
        if cursor < chars.count {
            tokens.append(.text(String(chars[cursor..<chars.count])))
        }
        return tokens
    }

    private static func isSimpleMathAtom(_ token: String) -> Bool {
        guard let regex = atomRegex else { return false }
        let range = NSRange(token.startIndex..., in: token)
        return regex.firstMatch(in: token, options: [], range: range) != nil
    }

    private static func isGroupedMathExpr(_ str: String) -> Bool {
        guard !str.isEmpty, str.count <= 28 else { return false }
        if let regex = try? NSRegularExpression(pattern: #"[a-zA-Z]{3,}"#) {
            let range = NSRange(str.startIndex..., in: str)
            for match in regex.matches(in: str, range: range) {
                if let r = Range(match.range, in: str), !mathFunctionNames.contains(str[r].lowercased()) {
                    return false
                }
            }
        }
        return str.contains(where: { $0.isNumber || $0.isLetter || $0 == "π" || $0 == "θ" || $0 == "√" })
    }

    private static func stripOuterParens(_ str: String) -> String {
        let chars = Array(str)
        if chars.count >= 2, chars.first == "(", chars.last == ")",
           findMatchingClose(chars: chars, openIndex: 0, open: "(", close: ")") == chars.count - 1 {
            return String(chars[1..<(chars.count - 1)]).trimmingCharacters(in: .whitespaces)
        }
        return str
    }

    private static func scanLeftOperand(
        chars: [Character],
        endIdx: Int
    ) -> (start: Int, raw: String, grouped: Bool, canUnwrap: Bool)? {
        guard endIdx >= 0 else { return nil }
        let ch = chars[endIdx]

        if ch == ")" {
            guard let openIdx = findMatchingOpen(chars: chars, closeIndex: endIdx, open: "(", close: ")") else { return nil }
            var start = openIdx
            if start > 0 && chars[start - 1] == "√" { start -= 1 }
            let inner = String(chars[(openIdx + 1)..<endIdx])
            guard isGroupedMathExpr(inner) else { return nil }
            return (start, String(chars[start...endIdx]), true, start == openIdx)
        }

        if ch == "|" {
            var openIdx = endIdx - 1
            while openIdx >= 0 && chars[openIdx] != "|" { openIdx -= 1 }
            guard openIdx >= 0 else { return nil }
            let inner = String(chars[(openIdx + 1)..<endIdx])
            guard isGroupedMathExpr(inner) else { return nil }
            return (openIdx, String(chars[openIdx...endIdx]), true, false)
        }

        var start = endIdx
        while start >= 0 {
            let c = chars[start]
            if c == "-" || c.unicodeScalars.allSatisfy({ delimiterChars.contains($0) }) { break }
            start -= 1
        }
        start += 1
        guard start <= endIdx else { return nil }
        let token = String(chars[start...endIdx])
        guard isSimpleMathAtom(token) else { return nil }
        return (start, token, false, false)
    }

    private static func scanRightOperand(
        chars: [Character],
        startIdx: Int
    ) -> (end: Int, raw: String, grouped: Bool, canUnwrap: Bool)? {
        guard startIdx < chars.count else { return nil }
        let ch = chars[startIdx]

        if ch == "(" {
            guard let closeIdx = findMatchingClose(chars: chars, openIndex: startIdx, open: "(", close: ")") else { return nil }
            let inner = String(chars[(startIdx + 1)..<closeIdx])
            guard isGroupedMathExpr(inner) else { return nil }
            var end = closeIdx + 1
            while end < chars.count && unicodeSuperscripts[chars[end]] != nil { end += 1 }
            return (end, String(chars[startIdx..<end]), true, end == closeIdx + 1)
        }

        if ch == "√", startIdx + 1 < chars.count, chars[startIdx + 1] == "(" {
            guard let closeIdx = findMatchingClose(chars: chars, openIndex: startIdx + 1, open: "(", close: ")") else { return nil }
            let inner = String(chars[(startIdx + 2)..<closeIdx])
            guard isGroupedMathExpr(inner) else { return nil }
            return (closeIdx + 1, String(chars[startIdx...closeIdx]), true, false)
        }

        if ch == "|" {
            var closeIdx = startIdx + 1
            while closeIdx < chars.count && chars[closeIdx] != "|" { closeIdx += 1 }
            guard closeIdx < chars.count else { return nil }
            let inner = String(chars[(startIdx + 1)..<closeIdx])
            guard isGroupedMathExpr(inner) else { return nil }
            return (closeIdx + 1, String(chars[startIdx...closeIdx]), true, false)
        }

        // Math function call operand such as sin(2x), cos(x), ln(x), sqrt(x)
        let prefixEnd = min(chars.count, startIdx + 8)
        let prefix = String(chars[startIdx..<prefixEnd])
        for fn in ["sin(", "cos(", "tan(", "sec(", "csc(", "cot(", "ln(", "log(", "exp(", "sqrt("] {
            if prefix.hasPrefix(fn) {
                let parenIdx = startIdx + fn.count - 1
                if let closeIdx = findMatchingClose(chars: chars, openIndex: parenIdx, open: "(", close: ")") {
                    let inner = String(chars[(parenIdx + 1)..<closeIdx])
                    if isGroupedMathExpr(inner) {
                        var end = closeIdx + 1
                        while end < chars.count && unicodeSuperscripts[chars[end]] != nil { end += 1 }
                        return (end, String(chars[startIdx..<end]), true, false)
                    }
                }
                break
            }
        }

        var end = startIdx
        while end < chars.count {
            let c = chars[end]
            if c == "-" || c.unicodeScalars.allSatisfy({ delimiterChars.contains($0) }) { break }
            end += 1
        }
        guard end > startIdx else { return nil }
        let token = String(chars[startIdx..<end])
        guard isSimpleMathAtom(token) else { return nil }
        return (end, token, false, false)
    }

    /// Builds a styled `AttributedString` with true typographic superscripts, subscripts, and scaled integrals.
    static func attributed(
        _ input: String,
        fontSize: CGFloat,
        weight: Font.Weight = .regular,
        design: Font.Design = .default
    ) -> AttributedString {
        parseSegment(
            input,
            baseSize: fontSize,
            currentSize: fontSize,
            baselineOffset: 0,
            weight: weight,
            design: design,
            depth: 0
        )
    }

    private static func parseSegment(
        _ text: String,
        baseSize: CGFloat,
        currentSize: CGFloat,
        baselineOffset: CGFloat,
        weight: Font.Weight,
        design: Font.Design,
        depth: Int
    ) -> AttributedString {
        var output = AttributedString()
        let chars = Array(text)
        var i = 0
        var buffer = ""

        func flushBuffer() {
            guard !buffer.isEmpty else { return }
            var piece = AttributedString(buffer)
            piece.font = .system(size: currentSize, weight: weight, design: design).monospacedDigit()
            if baselineOffset != 0 {
                piece.baselineOffset = baselineOffset
            }
            output.append(piece)
            buffer = ""
        }

        let scriptScale: CGFloat = depth == 0 ? 0.68 : 0.78
        let nextSize = max(8, currentSize * scriptScale)
        let supOffset = baselineOffset + currentSize * (depth == 0 ? 0.36 : 0.28)
        let subOffset = baselineOffset - currentSize * (depth == 0 ? 0.22 : 0.16)

        while i < chars.count {
            let ch = chars[i]

            if ch == "∫" {
                flushBuffer()
                var integral = AttributedString("∫")
                integral.font = .system(size: currentSize * 1.18, weight: weight, design: .serif)
                integral.baselineOffset = baselineOffset - currentSize * 0.04
                output.append(integral)
                i += 1
                continue
            }

            if ch == "^", i + 1 < chars.count {
                flushBuffer()
                let (content, nextIndex) = extractScriptToken(chars: chars, start: i + 1, allowMultiCharIdentifier: true)
                if !content.isEmpty {
                    let rendered = parseSegment(
                        content,
                        baseSize: baseSize,
                        currentSize: nextSize,
                        baselineOffset: supOffset,
                        weight: weight,
                        design: design,
                        depth: depth + 1
                    )
                    output.append(rendered)
                    i = nextIndex
                    continue
                }
            }

            if ch == "_", i + 1 < chars.count {
                flushBuffer()
                let (content, nextIndex) = extractScriptToken(chars: chars, start: i + 1, allowMultiCharIdentifier: false)
                if !content.isEmpty {
                    let rendered = parseSegment(
                        content,
                        baseSize: baseSize,
                        currentSize: nextSize,
                        baselineOffset: subOffset,
                        weight: weight,
                        design: design,
                        depth: depth + 1
                    )
                    output.append(rendered)
                    i = nextIndex
                    continue
                }
            }

            if unicodeSuperscripts[ch] != nil {
                flushBuffer()
                var decoded = ""
                while i < chars.count, let mapped = unicodeSuperscripts[chars[i]] {
                    decoded.append(mapped)
                    i += 1
                }
                var sup = AttributedString(decoded)
                sup.font = .system(size: nextSize, weight: weight, design: design).monospacedDigit()
                sup.baselineOffset = supOffset
                output.append(sup)
                continue
            }

            if unicodeSubscripts[ch] != nil {
                flushBuffer()
                var decoded = ""
                while i < chars.count, let mapped = unicodeSubscripts[chars[i]] {
                    decoded.append(mapped)
                    i += 1
                }
                var sub = AttributedString(decoded)
                sub.font = .system(size: nextSize, weight: weight, design: design).monospacedDigit()
                sub.baselineOffset = subOffset
                output.append(sub)
                continue
            }

            buffer.append(ch)
            i += 1
        }

        flushBuffer()
        return output
    }

    private static func extractScriptToken(
        chars: [Character],
        start: Int,
        allowMultiCharIdentifier: Bool
    ) -> (String, Int) {
        guard start < chars.count else { return ("", start) }
        let first = chars[start]

        if first == "{" {
            if let endIdx = findMatchingClose(chars: chars, openIndex: start, open: "{", close: "}") {
                return (String(chars[(start + 1)..<endIdx]), endIdx + 1)
            }
        }

        if first == "(" {
            if let endIdx = findMatchingClose(chars: chars, openIndex: start, open: "(", close: ")") {
                return (String(chars[(start + 1)..<endIdx]), endIdx + 1)
            }
        }

        if first == "∞" {
            return ("∞", start + 1)
        }

        var end = start
        if first.isNumber {
            while end < chars.count && chars[end].isNumber {
                end += 1
            }
        } else if first.isLetter {
            if allowMultiCharIdentifier {
                while end < chars.count && (chars[end].isLetter || chars[end].isNumber) {
                    end += 1
                }
            } else {
                end = start + 1
            }
        }

        return (String(chars[start..<end]), end)
    }

    private static func findMatchingClose(
        chars: [Character],
        openIndex: Int,
        open: Character,
        close: Character
    ) -> Int? {
        var depth = 0
        var idx = openIndex
        while idx < chars.count {
            if chars[idx] == open {
                depth += 1
            } else if chars[idx] == close {
                depth -= 1
                if depth == 0 {
                    return idx
                }
            }
            idx += 1
        }
        return nil
    }

    private static func findMatchingOpen(
        chars: [Character],
        closeIndex: Int,
        open: Character,
        close: Character
    ) -> Int? {
        var depth = 0
        var idx = closeIndex
        while idx >= 0 {
            if chars[idx] == close {
                depth += 1
            } else if chars[idx] == open {
                depth -= 1
                if depth == 0 {
                    return idx
                }
            }
            idx -= 1
        }
        return nil
    }
}

// MARK: - Inline Wrapping Flow Layout for Mixed Text & Stacked Fractions

private struct MathInlineFlowLayout: Layout {
    var horizontalSpacing: CGFloat = 0
    var lineSpacing: CGFloat = 4

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxWidth = proposal.width ?? .infinity
        var lineWidth: CGFloat = 0
        var lineHeight: CGFloat = 0
        var totalWidth: CGFloat = 0
        var totalHeight: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if lineWidth > 0 && lineWidth + horizontalSpacing + size.width > maxWidth {
                totalWidth = max(totalWidth, lineWidth)
                totalHeight += lineHeight + lineSpacing
                lineWidth = size.width
                lineHeight = size.height
            } else {
                lineWidth += (lineWidth > 0 ? horizontalSpacing : 0) + size.width
                lineHeight = max(lineHeight, size.height)
            }
        }
        totalWidth = max(totalWidth, lineWidth)
        totalHeight += lineHeight
        return CGSize(width: totalWidth, height: totalHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var lines: [[(subview: LayoutSubview, size: CGSize)]] = []
        var currentLine: [(LayoutSubview, CGSize)] = []
        var currentWidth: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if !currentLine.isEmpty && currentWidth + horizontalSpacing + size.width > bounds.width {
                lines.append(currentLine)
                currentLine = [(subview, size)]
                currentWidth = size.width
            } else {
                currentLine.append((subview, size))
                currentWidth += (currentLine.count > 1 ? horizontalSpacing : 0) + size.width
            }
        }
        if !currentLine.isEmpty {
            lines.append(currentLine)
        }

        var y = bounds.minY
        for line in lines {
            let rowHeight = line.map { $0.size.height }.max() ?? 0
            var x = bounds.minX
            for (subview, size) in line {
                let centeredY = y + (rowHeight - size.height) / 2
                subview.place(at: CGPoint(x: x, y: centeredY), proposal: ProposedViewSize(size))
                x += size.width + horizontalSpacing
            }
            y += rowHeight + lineSpacing
        }
    }
}

/// Drop-in SwiftUI `Text` replacement that renders superscripts, subscripts, tabular numbers,
/// and stacked vertical fractions (numerator over denominator) cleanly.
struct MathRichText: View {
    let text: String
    let size: CGFloat
    var weight: Font.Weight = .regular
    var design: Font.Design = .default
    var allowStackedFractions: Bool = true

    private var inlineItems: [InlineItem] {
        guard allowStackedFractions else { return [.text(text)] }
        let tokens = MathTypesetter.tokenizeFractions(text)
        guard tokens.contains(where: {
            if case .fraction = $0 { return true }
            return false
        }) else {
            return [.text(text)]
        }

        // Split text tokens on whitespace so lines wrap smoothly around stacked fractions
        var items: [InlineItem] = []
        for token in tokens {
            switch token {
            case .fraction(let num, let den):
                items.append(.fraction(num, den))
            case .text(let chunk):
                let parts = splitPreservingTrailingSpaces(chunk)
                for p in parts where !p.isEmpty {
                    items.append(.text(p))
                }
            }
        }
        return items
    }

    var body: some View {
        let items = inlineItems
        if items.count == 1, case .text(let plain) = items[0] {
            Text(MathTypesetter.attributed(plain, fontSize: size, weight: weight, design: design))
        } else {
            MathInlineFlowLayout(horizontalSpacing: 0, lineSpacing: max(2, size * 0.22)) {
                ForEach(Array(items.enumerated()), id: \.offset) { _, item in
                    switch item {
                    case .text(let chunk):
                        Text(MathTypesetter.attributed(chunk, fontSize: size, weight: weight, design: design))
                            .fixedSize()
                    case .fraction(let num, let den):
                        StackedFractionView(
                            numerator: num,
                            denominator: den,
                            size: max(9, size * 0.78),
                            weight: weight,
                            design: design
                        )
                        .padding(.horizontal, 2)
                    }
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(text)
        }
    }

    private func splitPreservingTrailingSpaces(_ str: String) -> [String] {
        var result: [String] = []
        var current = ""
        for ch in str {
            current.append(ch)
            if ch == " " {
                result.append(current)
                current = ""
            }
        }
        if !current.isEmpty {
            result.append(current)
        }
        return result
    }

    private enum InlineItem {
        case text(String)
        case fraction(String, String)
    }
}

private struct StackedFractionView: View {
    let numerator: String
    let denominator: String
    let size: CGFloat
    let weight: Font.Weight
    let design: Font.Design

    var body: some View {
        VStack(spacing: 1) {
            Text(MathTypesetter.attributed(numerator, fontSize: size, weight: weight, design: design))
                .fixedSize()
                .padding(.horizontal, 2)
            Rectangle()
                .frame(height: 1)
                .frame(minWidth: 10)
            Text(MathTypesetter.attributed(denominator, fontSize: size, weight: weight, design: design))
                .fixedSize()
                .padding(.horizontal, 2)
        }
        .fixedSize(horizontal: true, vertical: true)
    }
}
