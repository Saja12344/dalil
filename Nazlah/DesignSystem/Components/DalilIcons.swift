import SwiftUI

/// Dalil's own duotone icon set, drawn from the "أيقونات دليلك" artboard.
/// Each glyph is ink outline + one category color, on a 120×120 grid.
/// This is the light cut: thinner ink (85%), a short hard shadow, and no faces.
/// In dark mode ink and paper swap (cream lines, dark fills) and the shadow is dropped.
enum DalilGlyph: String, CaseIterable, Identifiable {
    case pin
    case discover
    case map
    case cafe
    case restaurant
    case dessert
    case gym
    case park
    case pharmacy
    case health
    case grocery
    case shopping
    case station
    case exit
    case walk
    case transfer
    case events
    case tourism
    case featured
    case bookmark
    case saved
    case search
    case route
    case arrived
    case home
    case work
    case add

    var id: String { rawValue }
}

struct DalilIcon: View {
    var glyph: DalilGlyph
    var size: CGFloat = 32
    /// Replaces the glyph's main color (category color). Ink and paper stay fixed.
    var tint: Color? = nil
    var shadow: Bool = true
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        let dark = colorScheme == .dark
        let ink = dark ? Color(hex: "ECE6DB") : Color(hex: "111111")
        let paper = dark ? Color(hex: "1F1F1F") : Color.white
        let dropsShadow = shadow && !dark
        return Canvas { context, canvas in
            let scale = min(canvas.width, canvas.height) / 120
            context.translateBy(
                x: (canvas.width - 120 * scale) / 2,
                y: (canvas.height - 120 * scale) / 2
            )
            context.scaleBy(x: scale, y: scale)
            DalilIconPainter(context: context, tint: tint, shadow: dropsShadow, ink: ink, paper: paper).draw(glyph)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

extension PlaceCategory {
    var dalilGlyph: DalilGlyph {
        switch self {
        case .cafe, .cowork: return .cafe
        case .restaurant: return .restaurant
        case .dessert: return .dessert
        case .park, .viewpoint: return .park
        case .gym: return .gym
        case .pharmacy: return .pharmacy
        case .family: return .tourism
        default: return .pin
        }
    }
}

private struct DalilIconPainter {
    let context: GraphicsContext
    let tint: Color?
    let shadow: Bool
    let ink: Color
    let paper: Color

    private static let orange = Color(hex: "FF4E00")
    private static let green = Color(hex: "008E51")
    private static let gold = Color(hex: "F2A20C")
    private static let blue = Color(hex: "2E7DF0")
    private static let pink = Color(hex: "E6007E")

    let lightness: CGFloat = 0.85
    let shadowOffset: CGFloat = 3.5


    private func w(_ value: CGFloat) -> CGFloat { value * lightness }
    private func p(_ d: String) -> Path { SVGPathParser.path(d) }

    private func circle(_ cx: CGFloat, _ cy: CGFloat, _ r: CGFloat) -> Path {
        Path(ellipseIn: CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2))
    }

    private func ellipse(_ cx: CGFloat, _ cy: CGFloat, _ rx: CGFloat, _ ry: CGFloat) -> Path {
        Path(ellipseIn: CGRect(x: cx - rx, y: cy - ry, width: rx * 2, height: ry * 2))
    }

    private func rect(_ x: CGFloat, _ y: CGFloat, _ width: CGFloat, _ height: CGFloat, _ r: CGFloat) -> Path {
        Path(roundedRect: CGRect(x: x, y: y, width: width, height: height), cornerRadius: r, style: .continuous)
    }

    private func dropShadow(_ path: Path, offset: CGFloat? = nil) {
        guard shadow else { return }
        let o = offset ?? shadowOffset
        context.fill(path.offsetBy(dx: o, dy: o), with: .color(ink))
    }

    /// Filled shape with ink outline and the hard offset shadow.
    private func block(_ path: Path, _ fill: Color, line: CGFloat = 4) {
        dropShadow(path)
        shape(path, fill, line: line)
    }

    /// Filled shape with ink outline, no shadow.
    private func shape(_ path: Path, _ fill: Color, line: CGFloat = 4) {
        context.fill(path, with: .color(fill))
        stroke(path, line)
    }

    private func stroke(_ path: Path, _ width: CGFloat, color: Color? = nil, dash: [CGFloat] = []) {
        context.stroke(
            path,
            with: .color(color ?? ink),
            style: StrokeStyle(lineWidth: w(width), lineCap: .round, lineJoin: .round, dash: dash)
        )
    }

    private func fill(_ path: Path, _ color: Color? = nil) {
        context.fill(path, with: .color(color ?? ink))
    }

    func draw(_ glyph: DalilGlyph) {
        switch glyph {
        case .pin: svg(.pin)
        case .discover: discover()
        case .map: map()
        case .cafe: svg(.cafe)
        case .restaurant: svg(.restaurant)
        case .dessert: svg(.dessert)
        case .gym: svg(.gym)
        case .park: svg(.park)
        case .pharmacy: svg(.pharmacy)
        case .health: svg(.health)
        case .grocery: svg(.grocery)
        case .shopping: svg(.shopping)
        case .station: svg(.station)
        case .exit: svg(.exit)
        case .walk: svg(.walk)
        case .transfer: svg(.transfer)
        case .events: events()
        case .tourism: tourism()
        case .featured: featured()
        case .bookmark: bookmark()
        case .saved: saved()
        case .search: search()
        case .route: route()
        case .arrived: arrived()
        case .home: home()
        case .work: work()
        case .add: add()
        }
    }

    // MARK: - Flat SVG icons (32×32), sitting on a paper tile so the ink reads on black

    private func svg(_ glyph: DalilGlyph) {
        guard let art = DalilSvgArt.art(glyph) else { return }
        let tile = Path(roundedRect: CGRect(x: 2, y: 2, width: 116, height: 116), cornerRadius: 28)
        context.fill(tile, with: .color(Color(hex: "EDE8DF")))
        var icon = context
        icon.translateBy(x: 12, y: 12)
        icon.scaleBy(x: 96 / 32, y: 96 / 32)
        for layer in art {
            var piece = icon
            piece.translateBy(x: layer.dx, y: layer.dy)
            let path = SVGPathParser.path(layer.d)
            if let fill = layer.fill {
                piece.fill(path, with: .color(Color(hex: fill)))
            }
            if layer.stroke > 0 {
                piece.stroke(
                    path,
                    with: .color(Color(hex: "111111")),
                    style: StrokeStyle(lineWidth: layer.stroke, lineCap: .round, lineJoin: .round)
                )
            }
        }
    }

    private func discover() {
        let main = tint ?? Self.orange
        shape(rect(24, 22, 28, 40, 9), main)
        shape(rect(68, 22, 28, 40, 9), main)
        fill(rect(50, 38, 20, 16, 4))
        fill(circle(36, 74, 24))
        fill(circle(84, 74, 24))
        fill(ellipse(36, 74, 14, 10), paper)
        fill(ellipse(84, 74, 14, 10), paper)
        fill(circle(41, 74, 6))
        fill(circle(89, 74, 6))
    }

    private func map() {
        dropShadow(p("M16 30 L44 20 L76 30 L104 20 L104 96 L76 106 L44 96 L16 106 Z"))
        shape(p("M16 30 L44 20 L44 96 L16 106 Z"), paper)
        shape(p("M44 20 L76 30 L76 106 L44 96 Z"), tint ?? Self.green)
        shape(p("M76 30 L104 20 L104 96 L76 106 Z"), paper)
        stroke(p("M54 40 L54 92 M66 44 L66 96 M44 52 L76 62 M44 72 L76 82"), 2)
        stroke(p("M24 88 Q36 64 30 50"), 3, dash: [5, 5])
        shape(circle(90, 54, 8), Self.orange, line: 3)
    }

    private func events() {
        var rotated = context
        rotated.translateBy(x: 60, y: 60)
        rotated.rotate(by: .degrees(-12))
        rotated.translateBy(x: -60, y: -60)
        let painter = DalilIconPainter(context: rotated, tint: tint, shadow: shadow, ink: ink, paper: paper)
        painter.ticket()
    }

    fileprivate func ticket() {
        // The artboard's notches are SVG arcs; written here as two cubic quarter-circles each.
        let body = p(
            "M16 34 H104 V50 C98.477 50 94 54.477 94 60 C94 65.523 98.477 70 104 70 V86 H16 V70 " +
            "C21.523 70 26 65.523 26 60 C26 54.477 21.523 50 16 50 Z"
        )
        block(body, tint ?? Self.gold)
        stroke(p("M80 38 V82"), 3, dash: [5, 5])
        shape(p("M48 44 L53 55 L65 56 L56 64 L59 76 L48 69 L37 76 L40 64 L31 56 L43 55 Z"), paper, line: 3.5)
    }

    private func tourism() {
        fill(rect(40, 24, 32, 18, 5))
        let body = rect(14, 38, 92, 60, 14)
        block(body, tint ?? Self.blue)
        shape(circle(60, 68, 22), paper)
        fill(circle(60, 68, 11))
        fill(circle(56, 64, 3.5), paper)
        shape(rect(88, 46, 10, 7, 2), paper, line: 3)
    }

    private func featured() {
        block(p("M56 12 Q62 50 100 56 Q62 62 56 104 Q50 62 12 56 Q50 50 56 12 Z"), tint ?? Self.pink)
        stroke(p("M94 14 L94 30 M86 22 L102 22"), 4)
        fill(circle(98, 96, 5))
    }

    /// Empty ribbon. Used when the place is not saved yet.
    private func bookmark() {
        stroke(p("M30 14 H90 V106 L60 84 L30 106 Z"), 4)
    }

    /// Filled ribbon with a check. Only for a place that is already saved.
    private func saved() {
        block(p("M30 14 H90 V106 L60 84 L30 106 Z"), tint ?? Self.orange)
        let check = p("M42 48 L55 61 L78 36")
        context.stroke(check, with: .color(paper), style: StrokeStyle(lineWidth: 12, lineCap: .round, lineJoin: .round))
        stroke(check, 5)
    }

    private func search() {
        context.stroke(p("M76 76 L104 104"), with: .color(ink), style: StrokeStyle(lineWidth: 16, lineCap: .round))
        if shadow { fill(circle(55, 55, 34)) }
        shape(circle(50, 50, 34), paper)
        var lens = context
        lens.clip(to: circle(50, 50, 32))
        lens.stroke(
            p("M18 34 H82 M18 50 H82 M18 66 H82 M34 18 V82 M50 18 V82 M66 18 V82"),
            with: .color(tint ?? Self.green),
            lineWidth: w(3)
        )
        shape(circle(50, 50, 10), Self.orange)
    }

    private func route() {
        stroke(p("M22 98 C22 60 76 84 70 54 C66 36 84 40 88 46"), 5, dash: [2, 10])
        fill(circle(22, 98, 11))
        fill(circle(22, 98, 4), paper)
        let drop = p("M92 12 C80 12 72 21 72 32 C72 48 92 64 92 64 C92 64 112 48 112 32 C112 21 104 12 92 12 Z")
        dropShadow(drop, offset: 3)
        shape(drop, tint ?? Self.orange)
        shape(circle(92, 32, 7), paper, line: 3)
    }

    private func arrived() {
        let check = p("M18 62 L46 90 L102 30")
        let outer: CGFloat = 16 + w(4) * 2
        if shadow {
            context.stroke(
                check.offsetBy(dx: shadowOffset, dy: shadowOffset),
                with: .color(ink),
                style: StrokeStyle(lineWidth: outer, lineCap: .round, lineJoin: .round)
            )
        }
        context.stroke(check, with: .color(ink), style: StrokeStyle(lineWidth: outer, lineCap: .round, lineJoin: .round))
        context.stroke(check, with: .color(tint ?? Self.green), style: StrokeStyle(lineWidth: 16, lineCap: .round, lineJoin: .round))
    }

    // MARK: - Same rules, for slots the artboard did not cover

    private func home() {
        block(p("M18 58 L60 20 L102 58 V102 H18 Z"), tint ?? Self.orange)
        fill(rect(49, 70, 22, 32, 5))
        shape(rect(76, 64, 14, 12, 3), paper, line: 3)
    }

    private func work() {
        stroke(p("M44 38 V30 Q44 22 52 22 H68 Q76 22 76 30 V38"), 5)
        block(rect(14, 38, 92, 62, 12), tint ?? Self.blue)
        stroke(p("M14 64 H106"), 4)
        shape(rect(52, 56, 16, 16, 4), paper, line: 3.5)
    }

    private func add() {
        block(circle(60, 60, 40), tint ?? paper)
        context.stroke(
            p("M60 40 V80 M40 60 H80"),
            with: .color(ink),
            style: StrokeStyle(lineWidth: 9, lineCap: .round)
        )
    }
}

private struct SvgLayer {
    var d: String
    var fill: String?
    var stroke: CGFloat = 0
    var dx: CGFloat = 0
    var dy: CGFloat = 0
}

private enum DalilSvgArt {
    private static let pink = "E6007E"
    private static let green = "008E51"
    private static let blue = "2E7DF0"
    private static let ink = "111111"
    private static let paper = "FFFFFF"

    static func art(_ glyph: DalilGlyph) -> [SvgLayer]? {
        switch glyph {
        case .cafe:
            return colored(
                "M8 13h14v6a6 6 0 0 1-6 6h-2a6 6 0 0 1-6-6z",
                pink,
                extra: [
                    SvgLayer(d: "M22 15h1.5a3 3 0 0 1 0 6H21.6", stroke: 2.2),
                    SvgLayer(d: "M5 28h20", stroke: 2.2),
                    SvgLayer(d: "M12.5 5.5c-1.6 1.6 1.6 2.4 0 4", stroke: 2.2),
                    SvgLayer(d: "M17.5 5.5c-1.6 1.6 1.6 2.4 0 4", stroke: 2.2)
                ]
            )
        case .restaurant:
            return colored(
                "M16 10.5a7 7 0 1 1 0 14a7 7 0 1 1 0-14z",
                pink,
                extra: [
                    SvgLayer(d: "M16 14a3.5 3.5 0 1 1 0 7", stroke: 2.2),
                    SvgLayer(d: "M4.5 5v6a2 2 0 0 0 4 0V5", stroke: 2.2),
                    SvgLayer(d: "M6.5 11v16", stroke: 2.2),
                    SvgLayer(d: "M27.5 5c-2 1.2-3 4-3 8.5h3V27", stroke: 2.2)
                ]
            )
        case .dessert:
            return colored(
                "M16 5a6 6 0 0 1 6 6c0 1.4-.4 2.4-1 3H11c-.6-.6-1-1.6-1-3a6 6 0 0 1 6-6z",
                pink,
                extra: [
                    SvgLayer(d: "M10.5 14 16 28l5.5-14", stroke: 2.2),
                    SvgLayer(d: "M12.4 19l5.4-3.6", stroke: 2.2),
                    SvgLayer(d: "M13.8 23l5-3.4", stroke: 2.2)
                ]
            )
        case .gym:
            return [
                shadow("M5 10h4.5v12H5a1.5 1.5 0 0 1-1.5-1.5v-9A1.5 1.5 0 0 1 5 10z"),
                shadow("M22.5 10H27a1.5 1.5 0 0 1 1.5 1.5v9A1.5 1.5 0 0 1 27 22h-4.5z"),
                SvgLayer(d: "M5 10h4.5v12H5a1.5 1.5 0 0 1-1.5-1.5v-9A1.5 1.5 0 0 1 5 10z", fill: pink),
                SvgLayer(d: "M22.5 10H27a1.5 1.5 0 0 1 1.5 1.5v9A1.5 1.5 0 0 1 27 22h-4.5z", fill: pink),
                SvgLayer(d: "M5 10h4.5v12H5a1.5 1.5 0 0 1-1.5-1.5v-9A1.5 1.5 0 0 1 5 10z", stroke: 2.2),
                SvgLayer(d: "M22.5 10H27a1.5 1.5 0 0 1 1.5 1.5v9A1.5 1.5 0 0 1 27 22h-4.5z", stroke: 2.2),
                SvgLayer(d: "M9.5 16h13", stroke: 2.2),
                SvgLayer(d: "M11.5 13v6", stroke: 2.2),
                SvgLayer(d: "M20.5 13v6", stroke: 2.2)
            ]
        case .park:
            return colored(
                "M16 4a8 8 0 0 1 8 8a8 8 0 0 1-8 8a8 8 0 0 1-8-8a8 8 0 0 1 8-8z",
                green,
                extra: [
                    SvgLayer(d: "M16 13v15", stroke: 2.2),
                    SvgLayer(d: "M16 18l3.5-3", stroke: 2.2),
                    SvgLayer(d: "M8 28h16", stroke: 2.2)
                ]
            )
        case .pharmacy:
            return colored(
                "M11 5h10a6 6 0 0 1 6 6v10a6 6 0 0 1-6 6H11a6 6 0 0 1-6-6V11a6 6 0 0 1 6-6z",
                green,
                extra: [
                    SvgLayer(d: "M16 10.5v11", stroke: 2.6),
                    SvgLayer(d: "M10.5 16h11", stroke: 2.6)
                ]
            )
        case .health:
            return colored(
                "M16 27C6.5 20.5 4 15 6.6 10.6 9.3 6.1 13.8 7 16 10.2 18.2 7 22.7 6.1 25.4 10.6 28 15 25.5 20.5 16 27z",
                green,
                extra: [SvgLayer(d: "M9 16.5h3.5l2-3.8 3 7 2-3.2h3.5", stroke: 2.2)]
            )
        case .grocery:
            return colored(
                "M5.5 14h21l-2.6 12.5H8.1z",
                blue,
                extra: [
                    SvgLayer(d: "M10 14l4.5-7.5", stroke: 2.2),
                    SvgLayer(d: "M22 14l-4.5-7.5", stroke: 2.2),
                    SvgLayer(d: "M12 18v5", stroke: 2.2),
                    SvgLayer(d: "M16 18v5", stroke: 2.2),
                    SvgLayer(d: "M20 18v5", stroke: 2.2)
                ]
            )
        case .shopping:
            return colored(
                "M7.5 11.5h17l-1.2 15.5H8.7z",
                blue,
                extra: [
                    SvgLayer(d: "M12 11.5V9.5a4 4 0 0 1 8 0v2", stroke: 2.2),
                    SvgLayer(d: "M12 15.5v.5", stroke: 2.2),
                    SvgLayer(d: "M20 15.5v.5", stroke: 2.2)
                ]
            )
        case .station:
            return paper(
                "M16 4.5a8 8 0 0 1 8 8v8.5a3 3 0 0 1-3 3H11a3 3 0 0 1-3-3v-8.5a8 8 0 0 1 8-8z",
                extra: [
                    SvgLayer(d: "M8.5 15h15", stroke: 2.2),
                    SvgLayer(d: "M12 19.5v.3", stroke: 2.2),
                    SvgLayer(d: "M20 19.5v.3", stroke: 2.2),
                    SvgLayer(d: "M11.5 24l-3 4", stroke: 2.2),
                    SvgLayer(d: "M20.5 24l3 4", stroke: 2.2)
                ]
            )
        case .exit:
            return paper(
                "M7 5h12v22H7z",
                extra: [
                    SvgLayer(d: "M15.5 16.5v.3", stroke: 2.2),
                    SvgLayer(d: "M21 16h8", stroke: 2.2),
                    SvgLayer(d: "M25.5 12.5 29 16l-3.5 3.5", stroke: 2.2),
                    SvgLayer(d: "M4 27h17", stroke: 2.2)
                ]
            )
        case .walk:
            return paper(
                "M17.5 4.5a2.6 2.6 0 1 1 0 5.2a2.6 2.6 0 1 1 0-5.2z",
                extra: [
                    SvgLayer(d: "M15.5 12l-3.5 4 3 1.5", stroke: 2.2),
                    SvgLayer(d: "M15.5 12l3 1 2.5 4", stroke: 2.2),
                    SvgLayer(d: "M15.5 12l-1.5 7.5 4 3.5 1 5.5", stroke: 2.2),
                    SvgLayer(d: "M14 19.5l-3.5 8", stroke: 2.2)
                ]
            )
        case .transfer:
            return paper(
                "M16 5.5a10.5 10.5 0 1 1 0 21a10.5 10.5 0 1 1 0-21z",
                extra: [
                    SvgLayer(d: "M11 13.5h10", stroke: 2.2),
                    SvgLayer(d: "M18 10.5l3 3-3 3", stroke: 2.2),
                    SvgLayer(d: "M21 18.5H11", stroke: 2.2),
                    SvgLayer(d: "M14 15.5l-3 3 3 3", stroke: 2.2)
                ]
            )
        case .pin:
            return paper(
                "M16 28s-9-8.2-9-15a9 9 0 0 1 18 0c0 6.8-9 15-9 15z",
                extra: [SvgLayer(d: "M16 9.5a3.5 3.5 0 1 1 0 7a3.5 3.5 0 1 1 0-7z", stroke: 2.2)]
            )
        default:
            return nil
        }
    }

    private static func shadow(_ d: String) -> SvgLayer {
        SvgLayer(d: d, fill: ink, dx: 1.6, dy: 1.6)
    }

    private static func colored(_ d: String, _ fill: String, extra: [SvgLayer]) -> [SvgLayer] {
        [shadow(d), SvgLayer(d: d, fill: fill), SvgLayer(d: d, stroke: 2.2)] + extra
    }

    private static func paper(_ d: String, extra: [SvgLayer]) -> [SvgLayer] {
        [shadow(d), SvgLayer(d: d, fill: paper), SvgLayer(d: d, stroke: 2.2)] + extra
    }
}

/// SVG path reader for the mark and the flat icons. Handles absolute and relative
/// commands, including arcs, so the supplied icon paths can be drawn directly.
enum SVGPathParser {
    static func path(_ d: String) -> Path {
        let tokens = tokenize(d)
        var path = Path()
        var index = 0
        var command: Character = "M"
        var current = CGPoint.zero
        var start = CGPoint.zero
        var cubicControl = CGPoint.zero
        var hasCubic = false

        func number() -> CGFloat {
            defer { index += 1 }
            guard index < tokens.count else { return 0 }
            return CGFloat(Double(tokens[index]) ?? 0)
        }

        func point(relative: Bool) -> CGPoint {
            let raw = CGPoint(x: number(), y: number())
            return relative ? CGPoint(x: current.x + raw.x, y: current.y + raw.y) : raw
        }

        while index < tokens.count {
            if let first = tokens[index].first, first.isLetter {
                command = first
                index += 1
            }
            let relative = command.isLowercase
            switch command {
            case "M", "m":
                current = point(relative: relative && !path.isEmpty)
                start = current
                path.move(to: current)
                command = relative ? "l" : "L"
                hasCubic = false
            case "L", "l":
                current = point(relative: relative)
                path.addLine(to: current)
                hasCubic = false
            case "H", "h":
                let value = number()
                current.x = relative ? current.x + value : value
                path.addLine(to: current)
                hasCubic = false
            case "V", "v":
                let value = number()
                current.y = relative ? current.y + value : value
                path.addLine(to: current)
                hasCubic = false
            case "C", "c":
                let c1 = point(relative: relative)
                let c2 = point(relative: relative)
                current = point(relative: relative)
                path.addCurve(to: current, control1: c1, control2: c2)
                cubicControl = c2
                hasCubic = true
            case "S", "s":
                let reflected = hasCubic
                    ? CGPoint(x: current.x * 2 - cubicControl.x, y: current.y * 2 - cubicControl.y)
                    : current
                let c2 = point(relative: relative)
                current = point(relative: relative)
                path.addCurve(to: current, control1: reflected, control2: c2)
                cubicControl = c2
                hasCubic = true
            case "Q", "q":
                let control = point(relative: relative)
                current = point(relative: relative)
                path.addQuadCurve(to: current, control: control)
                hasCubic = false
            case "A", "a":
                let rx = abs(number())
                let ry = abs(number())
                let rotation = number()
                let large = number() != 0
                let sweep = number() != 0
                let end = point(relative: relative)
                addArc(to: &path, from: current, to: end, rx: rx, ry: ry, rotation: rotation, large: large, sweep: sweep)
                current = end
                hasCubic = false
            case "Z", "z":
                path.closeSubpath()
                current = start
                hasCubic = false
            default:
                index += 1
                hasCubic = false
            }
        }
        return path
    }

    private static func addArc(
        to path: inout Path,
        from start: CGPoint,
        to end: CGPoint,
        rx: CGFloat,
        ry: CGFloat,
        rotation: CGFloat,
        large: Bool,
        sweep: Bool
    ) {
        if rx == 0 || ry == 0 || start == end {
            path.addLine(to: end)
            return
        }
        var rx = rx
        var ry = ry
        let phi = rotation * .pi / 180
        let cosPhi = cos(phi)
        let sinPhi = sin(phi)
        let dx = (start.x - end.x) / 2
        let dy = (start.y - end.y) / 2
        let x1p = cosPhi * dx + sinPhi * dy
        let y1p = -sinPhi * dx + cosPhi * dy
        var rxsq = rx * rx
        var rysq = ry * ry
        let lambda = (x1p * x1p) / rxsq + (y1p * y1p) / rysq
        if lambda > 1 {
            let scale = sqrt(lambda)
            rx *= scale
            ry *= scale
            rxsq = rx * rx
            rysq = ry * ry
        }
        let numerator = max(0, rxsq * rysq - rxsq * y1p * y1p - rysq * x1p * x1p)
        let denominator = rxsq * y1p * y1p + rysq * x1p * x1p
        let root = denominator == 0 ? 0 : sqrt(numerator / denominator)
        let sign: CGFloat = large == sweep ? -1 : 1
        let cxp = sign * root * rx * y1p / ry
        let cyp = sign * root * -ry * x1p / rx
        let center = CGPoint(
            x: cosPhi * cxp - sinPhi * cyp + (start.x + end.x) / 2,
            y: sinPhi * cxp + cosPhi * cyp + (start.y + end.y) / 2
        )

        func vectorAngle(_ ux: CGFloat, _ uy: CGFloat, _ vx: CGFloat, _ vy: CGFloat) -> CGFloat {
            let cross = ux * vy - uy * vx
            let dot = ux * vx + uy * vy
            let magnitude = sqrt(ux * ux + uy * uy) * sqrt(vx * vx + vy * vy)
            let ratio = magnitude == 0 ? 0 : min(1, max(-1, dot / magnitude))
            return (cross < 0 ? -1 : 1) * acos(ratio)
        }

        let startAngle = vectorAngle(1, 0, (x1p - cxp) / rx, (y1p - cyp) / ry)
        var delta = vectorAngle((x1p - cxp) / rx, (y1p - cyp) / ry, (-x1p - cxp) / rx, (-y1p - cyp) / ry)
        if !sweep, delta > 0 { delta -= 2 * .pi }
        if sweep, delta < 0 { delta += 2 * .pi }

        let segments = max(1, Int(ceil(abs(delta) / (.pi / 2))))
        let piece = delta / CGFloat(segments)
        for step in 0..<segments {
            let t1 = startAngle + piece * CGFloat(step)
            let t2 = t1 + piece
            let alpha = sin(piece) * (sqrt(4 + 3 * pow(tan(piece / 2), 2)) - 1) / 3
            func unit(_ angle: CGFloat) -> CGPoint {
                CGPoint(x: rx * cos(angle), y: ry * sin(angle))
            }
            func placed(_ point: CGPoint) -> CGPoint {
                CGPoint(
                    x: cosPhi * point.x - sinPhi * point.y + center.x,
                    y: sinPhi * point.x + cosPhi * point.y + center.y
                )
            }
            let p1 = placed(unit(t1))
            let p2 = placed(unit(t2))
            let d1 = placed(CGPoint(x: -rx * sin(t1), y: ry * cos(t1)))
            let d2 = placed(CGPoint(x: -rx * sin(t2), y: ry * cos(t2)))
            let origin = placed(.zero)
            path.addCurve(
                to: p2,
                control1: CGPoint(x: p1.x + alpha * (d1.x - origin.x), y: p1.y + alpha * (d1.y - origin.y)),
                control2: CGPoint(x: p2.x - alpha * (d2.x - origin.x), y: p2.y - alpha * (d2.y - origin.y))
            )
        }
    }

    private static func tokenize(_ d: String) -> [String] {
        var tokens: [String] = []
        var current = ""
        func flush() {
            if !current.isEmpty {
                tokens.append(current)
                current = ""
            }
        }
        for character in d {
            if character.isLetter {
                flush()
                tokens.append(String(character))
            } else if character == " " || character == "," || character == "\n" {
                flush()
            } else if character == "-" {
                flush()
                current = "-"
            } else {
                current.append(character)
            }
        }
        flush()
        return tokens
    }
}

#if DEBUG
#Preview("Dalil icons") {
    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 4), spacing: 16) {
        ForEach(DalilGlyph.allCases) { glyph in
            VStack {
                DalilIcon(glyph: glyph, size: 56)
                Text(glyph.rawValue).font(.caption)
            }
        }
    }
    .padding()
    .background(AppColors.warmBackground)
}
#endif
