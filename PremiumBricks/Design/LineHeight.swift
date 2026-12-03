import SwiftUI
import UIKit

extension View {
    /// Gives text the line height the mockup uses for its text style.
    ///
    /// Figma's iOS text styles put text on taller lines than the font's own (15 pt text on 20 pt
    /// lines, for example), and SwiftUI uses the font's own. The difference is added between lines
    /// and as padding above the first line and below the last, half each. It grows with Dynamic Type
    /// together with the text.
    func lineHeight(_ height: CGFloat, for style: UIFont.TextStyle) -> some View {
        modifier(LineHeight(height: height, style: style))
    }
}

private struct LineHeight: ViewModifier {
    let height: CGFloat
    let style: UIFont.TextStyle

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    func body(content: Content) -> some View {
        let traits = UITraitCollection(preferredContentSizeCategory: UIContentSizeCategory(dynamicTypeSize))
        let fontLineHeight = UIFont.preferredFont(forTextStyle: style, compatibleWith: traits).lineHeight
        let target = UIFontMetrics(forTextStyle: style).scaledValue(for: height, compatibleWith: traits)
        let extra = max(0, target - fontLineHeight)
        return content
            .lineSpacing(extra)
            .padding(.vertical, extra / 2)
    }
}
