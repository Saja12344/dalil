import SwiftUI

/// Flat horizontal D-arrow from dalil-mark.svg. The cutout is an even-odd hole.
/// The D always points the same way. Language can flip the layout, never the mark.
struct BrandMark: View {
    var size: CGFloat = 28
    var color: Color = Color(hex: "FF591F")
    var green: Bool = false

    var body: some View {
        DalilLogoShape()
            .fill(green ? AppColors.mint : color, style: FillStyle(eoFill: true))
            .frame(width: size, height: size)
            .environment(\.layoutDirection, .leftToRight)
            .flipsForRightToLeftLayoutDirection(false)
            .accessibilityHidden(true)
    }
}

struct DalilLogoShape: Shape {
    func path(in rect: CGRect) -> Path {
        let mark = SVGPathParser.path(
            "M26 6H62L94 38V62L62 94H6Z M17.6 43H50V22L78 50L50 78V57H14.4Z"
        )
        let box = CGRect(x: 0, y: 0, width: 100, height: 100)
        let scale = min(rect.width / box.width, rect.height / box.height)
        let dx = rect.midX - box.midX * scale
        let dy = rect.midY - box.midY * scale
        return mark.applying(CGAffineTransform(a: scale, b: 0, c: 0, d: scale, tx: dx, ty: dy))
    }
}

struct NazlahWordmark: View {
    @EnvironmentObject private var settings: AppSettings
    var compact: Bool = false
    var subtitle: LocalizedStringKey? = "app.tagline"

    var body: some View {
        HStack(spacing: 8) {
            BrandMark(size: compact ? 32 : 36)
            VStack(alignment: .leading, spacing: 0) {
                Text(DalilCopy.t("brand", settings.language))
                    .font(compact ? AppTypography.extraBold(20) : AppTypography.bold(24))
                    .foregroundStyle(AppColors.primaryText)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .lineLimit(1)
                if let subtitle {
                    Text(subtitle)
                        .font(AppTypography.regular(11))
                        .foregroundStyle(AppColors.secondaryText)
                        .multilineTextAlignment(.leading)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .lineLimit(1)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .accessibilityElement(children: .combine)
    }
}
