// DiagramCanvasView.swift
// Reusable native SwiftUI parametric vector diagrams shared across LemmaApp,
// Home Screen widgets (.systemMedium / .systemLarge), and Rich Lock Screen Notifications.

import SwiftUI

struct DiagramCanvasView: View {
    let spec: DiagramSpec
    var inkColor: Color = ChalkPalette.inkPrimary
    var mutedColor: Color = ChalkPalette.inkSecondary
    var showGrid: Bool = true
    var height: CGFloat = 120

    var body: some View {
        ZStack {
            if showGrid {
                DraftingGridBackground(lineColor: inkColor.opacity(0.05))
            }

            switch spec.type {
            case "right_triangle":
                RightTriangleDiagram(spec: spec, ink: inkColor, muted: mutedColor)
            case "parabola_line":
                ParabolaLineDiagram(spec: spec, ink: inkColor, muted: mutedColor)
            case "circle_sector":
                CircleSectorDiagram(spec: spec, ink: inkColor, muted: mutedColor)
            case "parallel_transversal":
                ParallelTransversalDiagram(spec: spec, ink: inkColor, muted: mutedColor)
            case "coordinate_triangle":
                CoordinateTriangleDiagram(spec: spec, ink: inkColor, muted: mutedColor)
            default:
                EmptyView()
            }
        }
        .frame(height: height)
        .frame(maxWidth: .infinity)
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spec.alt ?? "Mathematical diagram")
    }
}

private struct DraftingGridBackground: View {
    let lineColor: Color

    var body: some View {
        Canvas { context, size in
            let step: CGFloat = 14
            var path = Path()
            var x: CGFloat = 0
            while x <= size.width {
                path.move(to: CGPoint(x: x, y: 0))
                path.addLine(to: CGPoint(x: x, y: size.height))
                x += step
            }
            var y: CGFloat = 0
            while y <= size.height {
                path.move(to: CGPoint(x: 0, y: y))
                path.addLine(to: CGPoint(x: size.width, y: y))
                y += step
            }
            context.stroke(path, with: .color(lineColor), lineWidth: 1)
        }
    }
}

// MARK: - 1. Right Triangle

private struct RightTriangleDiagram: View {
    let spec: DiagramSpec
    let ink: Color
    let muted: Color

    var body: some View {
        let vertices = spec.vertices ?? ["A", "B", "C"]
        let vTop = vertices.indices.contains(0) ? vertices[0] : "A"
        let vRight = vertices.indices.contains(1) ? vertices[1] : "B"
        let vCorner = vertices.indices.contains(2) ? vertices[2] : "C"
        let legA = spec.legA ?? "6"
        let legB = spec.legB ?? "8"
        let hyp = spec.hypotenuse ?? "?"

        Canvas { context, size in
            let padX = size.width * 0.17
            let padTop = size.height * 0.18
            let padBottom = size.height * 0.82

            let c = CGPoint(x: padX, y: padBottom)
            let a = CGPoint(x: padX, y: padTop)
            let b = CGPoint(x: size.width - padX, y: padBottom)

            var triangle = Path()
            triangle.move(to: c)
            triangle.addLine(to: b)
            triangle.addLine(to: a)
            triangle.closeSubpath()
            context.fill(triangle, with: .color(ink.opacity(0.05)))
            context.stroke(triangle, with: .color(ink), lineWidth: 2)

            // Right angle marker at C
            let sq: CGFloat = 11
            var rightAngle = Path()
            rightAngle.move(to: CGPoint(x: c.x, y: c.y - sq))
            rightAngle.addLine(to: CGPoint(x: c.x + sq, y: c.y - sq))
            rightAngle.addLine(to: CGPoint(x: c.x + sq, y: c.y))
            context.stroke(rightAngle, with: .color(ink), lineWidth: 1.5)

            // Labels
            context.draw(Text(vCorner).font(.caption.bold()).foregroundStyle(ink), at: CGPoint(x: c.x - 12, y: c.y + 4))
            context.draw(Text(vTop).font(.caption.bold()).foregroundStyle(ink), at: CGPoint(x: a.x - 12, y: a.y))
            context.draw(Text(vRight).font(.caption.bold()).foregroundStyle(ink), at: CGPoint(x: b.x + 12, y: b.y + 4))

            context.draw(Text(legA).font(.caption2.monospacedDigit()).foregroundStyle(muted), at: CGPoint(x: c.x - 14, y: (a.y + c.y) / 2))
            context.draw(Text(legB).font(.caption2.monospacedDigit()).foregroundStyle(muted), at: CGPoint(x: (c.x + b.x) / 2, y: c.y + 11))
            context.draw(Text(hyp).font(.caption.bold().monospacedDigit()).foregroundStyle(ink), at: CGPoint(x: (a.x + b.x) / 2 + 12, y: (a.y + b.y) / 2 - 8))
        }
    }
}

// MARK: - 2. Parabola & Intersecting Line

private struct ParabolaLineDiagram: View {
    let spec: DiagramSpec
    let ink: Color
    let muted: Color

    var body: some View {
        let xMinLabel = spec.xMinLabel ?? "x = -1"
        let xMaxLabel = spec.xMaxLabel ?? "x = 2"

        Canvas { context, size in
            func pt(_ x: Double, _ y: Double) -> CGPoint {
                let nx = (x + 2.0) / 5.0
                let ny = 1.0 - (y + 0.5) / 6.0
                return CGPoint(x: size.width * (0.08 + nx * 0.84), y: size.height * (0.08 + ny * 0.84))
            }

            // Axes
            var axes = Path()
            axes.move(to: pt(-2, 0))
            axes.addLine(to: pt(3, 0))
            axes.move(to: pt(0, -0.4))
            axes.addLine(to: pt(0, 5.2))
            context.stroke(axes, with: .color(ink.opacity(0.22)), lineWidth: 1)

            // Shaded region between y = x^2 and y = x + 2 for x in [-1, 2]
            var shaded = Path()
            let steps = 40
            shaded.move(to: pt(-1, 1))
            for i in 0...steps {
                let x = -1.0 + 3.0 * Double(i) / Double(steps)
                shaded.addLine(to: pt(x, x * x))
            }
            shaded.addLine(to: pt(2, 4))
            shaded.closeSubpath()
            context.fill(shaded, with: .color(ink.opacity(0.14)))

            // Upward parabola y = x^2
            var parabola = Path()
            for i in 0...60 {
                let x = -1.9 + 4.2 * Double(i) / 60.0
                let p = pt(x, x * x)
                if i == 0 { parabola.move(to: p) } else { parabola.addLine(to: p) }
            }
            context.stroke(parabola, with: .color(ink.opacity(0.75)), lineWidth: 1.75)

            // Line y = x + 2
            var line = Path()
            line.move(to: pt(-1.6, 0.4))
            line.addLine(to: pt(2.4, 4.4))
            context.stroke(line, with: .color(ink), lineWidth: 2)

            // Intersection dots at (-1, 1) and (2, 4)
            for p in [pt(-1, 1), pt(2, 4)] {
                let rect = CGRect(x: p.x - 3.2, y: p.y - 3.2, width: 6.4, height: 6.4)
                context.fill(Path(ellipseIn: rect), with: .color(ink))
            }

            context.draw(Text(xMinLabel).font(.system(size: 10, design: .monospaced)).foregroundStyle(muted), at: CGPoint(x: pt(-1, 0).x - 8, y: pt(-1, 0).y + 10))
            context.draw(Text(xMaxLabel).font(.system(size: 10, design: .monospaced)).foregroundStyle(muted), at: CGPoint(x: pt(2, 4).x + 6, y: pt(2, 4).y - 12))
        }
    }
}

// MARK: - 3. Circle Sector

private struct CircleSectorDiagram: View {
    let spec: DiagramSpec
    let ink: Color
    let muted: Color

    var body: some View {
        let radiusLabel = spec.radius ?? "6"
        let angleDeg = spec.angleDeg ?? 60.0
        let angleLabel = spec.angleLabel ?? "\(Int(angleDeg))°"

        Canvas { context, size in
            let center = CGPoint(x: size.width * 0.5, y: size.height * 0.52)
            let radius = min(size.width, size.height) * 0.38
            let endAngle = Angle(degrees: -angleDeg)

            // Dashed full circle
            let circleRect = CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)
            context.stroke(
                Path(ellipseIn: circleRect),
                with: .color(ink.opacity(0.3)),
                style: StrokeStyle(lineWidth: 1.4, dash: [3, 3])
            )

            // Shaded sector
            var sector = Path()
            sector.move(to: center)
            sector.addLine(to: CGPoint(x: center.x + radius, y: center.y))
            sector.addArc(center: center, radius: radius, startAngle: .zero, endAngle: endAngle, clockwise: true)
            sector.closeSubpath()
            context.fill(sector, with: .color(ink.opacity(0.14)))
            context.stroke(sector, with: .color(ink), lineWidth: 2)

            // Angle arc
            var arc = Path()
            arc.addArc(center: center, radius: radius * 0.34, startAngle: .zero, endAngle: endAngle, clockwise: true)
            context.stroke(arc, with: .color(ink), lineWidth: 1.4)

            // Center dot
            context.fill(Path(ellipseIn: CGRect(x: center.x - 2.6, y: center.y - 2.6, width: 5.2, height: 5.2)), with: .color(ink))

            let midRad = (-angleDeg / 2.0) * .pi / 180.0
            context.draw(Text("O").font(.caption2.bold()).foregroundStyle(ink), at: CGPoint(x: center.x - 10, y: center.y + 2))
            context.draw(Text("r = \(radiusLabel)").font(.caption2.monospacedDigit()).foregroundStyle(muted), at: CGPoint(x: center.x + radius * 0.52, y: center.y + 12))
            context.draw(
                Text(angleLabel).font(.caption2.bold().monospacedDigit()).foregroundStyle(ink),
                at: CGPoint(x: center.x + CGFloat(cos(midRad)) * radius * 0.62, y: center.y + CGFloat(sin(midRad)) * radius * 0.62)
            )
        }
    }
}

// MARK: - 4. Parallel Lines & Transversal

private struct ParallelTransversalDiagram: View {
    let spec: DiagramSpec
    let ink: Color
    let muted: Color

    var body: some View {
        let knownAngle = spec.knownAngle ?? "115°"
        let unknownLabel = spec.unknownLabel ?? "x°"

        Canvas { context, size in
            let yTop = size.height * 0.32
            let yBot = size.height * 0.72
            let left = size.width * 0.1
            let right = size.width * 0.9

            var parallels = Path()
            parallels.move(to: CGPoint(x: left, y: yTop))
            parallels.addLine(to: CGPoint(x: right, y: yTop))
            parallels.move(to: CGPoint(x: left, y: yBot))
            parallels.addLine(to: CGPoint(x: right, y: yBot))
            context.stroke(parallels, with: .color(ink), lineWidth: 2)

            // Parallel arrows
            for y in [yTop, yBot] {
                var chev = Path()
                chev.move(to: CGPoint(x: left + 18, y: y - 4))
                chev.addLine(to: CGPoint(x: left + 24, y: y))
                chev.addLine(to: CGPoint(x: left + 18, y: y + 4))
                context.stroke(chev, with: .color(ink), lineWidth: 1.5)
            }

            // Transversal
            let tStart = CGPoint(x: size.width * 0.32, y: size.height * 0.1)
            let tEnd = CGPoint(x: size.width * 0.68, y: size.height * 0.92)
            var trans = Path()
            trans.move(to: tStart)
            trans.addLine(to: tEnd)
            context.stroke(trans, with: .color(ink), lineWidth: 1.8)

            // Exact intersection points on lines l and m
            let dx = tEnd.x - tStart.x
            let dy = tEnd.y - tStart.y
            let topX = tStart.x + dx * ((yTop - tStart.y) / dy)
            let botX = tStart.x + dx * ((yBot - tStart.y) / dy)
            let transAngleDeg = Double(atan2(dy, dx)) * 180.0 / .pi

            // Obtuse angle arc above line l, right of transversal (from 0° counter-clockwise to transAngle - 180°)
            var obtuseArc = Path()
            obtuseArc.addArc(
                center: CGPoint(x: topX, y: yTop),
                radius: 13,
                startAngle: .degrees(0),
                endAngle: .degrees(transAngleDeg - 180.0),
                clockwise: true
            )
            context.stroke(obtuseArc, with: .color(ink), lineWidth: 1.4)

            // Acute angle arc below line m, right of transversal (from 0° clockwise to transAngle)
            var acuteArc = Path()
            acuteArc.addArc(
                center: CGPoint(x: botX, y: yBot),
                radius: 13,
                startAngle: .degrees(0),
                endAngle: .degrees(transAngleDeg),
                clockwise: false
            )
            context.stroke(acuteArc, with: .color(ink), lineWidth: 1.4)

            context.draw(Text("l").font(.caption2.italic()).foregroundStyle(muted), at: CGPoint(x: right - 8, y: yTop - 9))
            context.draw(Text("m").font(.caption2.italic()).foregroundStyle(muted), at: CGPoint(x: right - 8, y: yBot - 9))
            context.draw(Text(knownAngle).font(.caption.bold().monospacedDigit()).foregroundStyle(ink), at: CGPoint(x: topX + 24, y: yTop - 11))
            context.draw(Text(unknownLabel).font(.caption.bold().monospacedDigit()).foregroundStyle(ink), at: CGPoint(x: botX + 22, y: yBot + 13))
        }
    }
}

// MARK: - 5. Coordinate Plane Triangle

private struct CoordinateTriangleDiagram: View {
    let spec: DiagramSpec
    let ink: Color
    let muted: Color

    var body: some View {
        let pointA = spec.pointA ?? "(0, 4)"
        let pointB = spec.pointB ?? "(6, 0)"

        Canvas { context, size in
            let origin = CGPoint(x: size.width * 0.25, y: size.height * 0.78)
            let top = CGPoint(x: origin.x, y: size.height * 0.22)
            let rightPt = CGPoint(x: size.width * 0.76, y: origin.y)

            // Axes
            var axes = Path()
            axes.move(to: CGPoint(x: size.width * 0.12, y: origin.y))
            axes.addLine(to: CGPoint(x: size.width * 0.9, y: origin.y))
            axes.move(to: CGPoint(x: origin.x, y: size.height * 0.1))
            axes.addLine(to: CGPoint(x: origin.x, y: size.height * 0.9))
            context.stroke(axes, with: .color(ink.opacity(0.32)), lineWidth: 1.2)

            // Shaded triangle
            var tri = Path()
            tri.move(to: origin)
            tri.addLine(to: top)
            tri.addLine(to: rightPt)
            tri.closeSubpath()
            context.fill(tri, with: .color(ink.opacity(0.14)))
            context.stroke(tri, with: .color(ink), lineWidth: 2)

            // Right angle marker
            let sq: CGFloat = 9
            var ra = Path()
            ra.move(to: CGPoint(x: origin.x, y: origin.y - sq))
            ra.addLine(to: CGPoint(x: origin.x + sq, y: origin.y - sq))
            ra.addLine(to: CGPoint(x: origin.x + sq, y: origin.y))
            context.stroke(ra, with: .color(ink), lineWidth: 1.3)

            // Intercept dots
            for pt in [top, rightPt] {
                context.fill(Path(ellipseIn: CGRect(x: pt.x - 3.2, y: pt.y - 3.2, width: 6.4, height: 6.4)), with: .color(ink))
            }

            context.draw(Text(pointA).font(.caption2.bold().monospacedDigit()).foregroundStyle(ink), at: CGPoint(x: top.x + 26, y: top.y))
            context.draw(Text(pointB).font(.caption2.bold().monospacedDigit()).foregroundStyle(ink), at: CGPoint(x: rightPt.x, y: rightPt.y + 13))
            context.draw(Text("O").font(.caption2.monospacedDigit()).foregroundStyle(muted), at: CGPoint(x: origin.x - 11, y: origin.y + 10))
        }
    }
}
