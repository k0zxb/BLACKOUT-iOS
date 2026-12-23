import SwiftUI

/// The BLACKOUT logotype. Its width follows from `height` (about 8.5 to 1).
struct Wordmark: View {
    var height: CGFloat = 16

    var body: some View {
        Canvas { context, _ in
            context.scaleBy(x: height / 100, y: height / 100)
            for glyph in wordmarkGlyphs {
                context.stroke(glyph.stroke, with: .color(.white), lineWidth: 13)
                context.fill(glyph.fill, with: .color(.white), style: FillStyle(eoFill: true))
                context.translateBy(x: glyph.advance, y: 0)
            }
        }
        .frame(width: height * wordmarkWidth / 100, height: height)
        .accessibilityElement()
        .accessibilityLabel("BLACKOUT")
    }
}

/// The app icon's mark: a black disc sliding off a disc of light. `size` is the outer diameter.
/// Decorative, so hidden from VoiceOver.
struct BlackoutMark: View {
    let size: CGFloat

    var body: some View {
        eclipse(diameter: size, hole: 0.845, shift: 0.0422)
            .fill(.white, style: FillStyle(eoFill: true))
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}

/// A disc with a smaller disc, moved up and right, cut out of it. Fill with the even-odd rule.
private func eclipse(diameter: CGFloat, hole: CGFloat, shift: CGFloat) -> Path {
    let inset = (1 - hole) / 2
    var path = Path(ellipseIn: CGRect(x: 0, y: 0, width: diameter, height: diameter))
    path.addEllipse(in: CGRect(
        x: diameter * (inset + shift),
        y: diameter * (inset - shift),
        width: diameter * hole,
        height: diameter * hole
    ))
    return path
}

// Letterforms on a 100-unit cap height, y down, 13-unit stroke. Strokes are centre lines.

private struct WordmarkGlyph {
    /// Letter width plus the optical gap to the next letter.
    let advance: CGFloat
    var stroke = Path()
    var fill = Path()
}

private let wordmarkGlyphs: [WordmarkGlyph] = [glyphB, glyphL, glyphA, glyphC, glyphK, glyphO, glyphU, glyphT]
private let wordmarkWidth: CGFloat = wordmarkGlyphs.reduce(0) { $0 + $1.advance }

private func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: y) }

private let glyphB = WordmarkGlyph(advance: 107.5, stroke: Path { path in
    path.move(to: point(6.5, 47.5))
    path.addLine(to: point(38, 47.5))
    path.addArc(center: point(38, 70.5), radius: 23, startAngle: .degrees(-90), endAngle: .degrees(90), clockwise: false)
    path.addLine(to: point(6.5, 93.5))
    path.addLine(to: point(6.5, 6.5))
    path.addLine(to: point(36, 6.5))
    path.addArc(center: point(36, 27), radius: 20.5, startAngle: .degrees(-90), endAngle: .degrees(90), clockwise: false)
    path.addLine(to: point(30, 47.5))
})

private let glyphL = WordmarkGlyph(advance: 76, stroke: Path { path in
    path.addLines([point(6.5, 0), point(6.5, 93.5), point(56, 93.5)])
})

private let glyphA = WordmarkGlyph(advance: 118, stroke: Path { path in
    path.addLines([point(22, 70), point(70, 70)])
}, fill: Path { path in
    path.addLines([point(0, 100), point(39, 0), point(53, 0), point(92, 100), point(78.1, 100), point(46, 17.7), point(13.9, 100)])
    path.closeSubpath()
})

private let glyphC = WordmarkGlyph(advance: 125, stroke: Path { path in
    path.addArc(center: point(50, 50), radius: 43.5, startAngle: .degrees(42), endAngle: .degrees(318), clockwise: false)
})

private let glyphK = WordmarkGlyph(advance: 106, stroke: Path { path in
    path.addLines([point(6.5, 0), point(6.5, 100)])
}, fill: Path { path in
    path.addLines([
        point(59.6, 0), point(78, 0), point(29, 49), point(80, 100),
        point(61.6, 100), point(19.8, 58.2), point(12, 66), point(12, 47.6)
    ])
    path.closeSubpath()
})

private let glyphO = WordmarkGlyph(advance: 136, fill: eclipse(diameter: 100, hole: 0.75, shift: 0.052))

private let glyphU = WordmarkGlyph(advance: 110, stroke: Path { path in
    path.move(to: point(6.5, 0))
    path.addLine(to: point(6.5, 60))
    path.addArc(center: point(40, 60), radius: 33.5, startAngle: .degrees(180), endAngle: .degrees(0), clockwise: true)
    path.addLine(to: point(73.5, 0))
})

private let glyphT = WordmarkGlyph(advance: 76, stroke: Path { path in
    path.addLines([point(0, 6.5), point(76, 6.5)])
    path.addLines([point(38, 6.5), point(38, 100)])
})
