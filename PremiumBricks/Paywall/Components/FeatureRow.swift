import SwiftUI

struct FeatureRow: View {
    let feature: Feature

    /// Grows with the text when the user picks a larger text size.
    @ScaledMetric(relativeTo: .subheadline) private var iconSize: CGFloat = 32

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            // Decorative: a plain Image(name) would make VoiceOver read the asset name before the text.
            Image(decorative: feature.icon)
                .resizable()
                .frame(width: iconSize, height: iconSize)
            VStack(alignment: .leading, spacing: 0) {
                Text(feature.title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Palette.featureTitle)
                    .lineHeight(20, for: .subheadline)
                Text(feature.subtitle)
                    .font(.subheadline)
                    .foregroundStyle(Palette.secondaryText)
                    .lineHeight(20, for: .subheadline)
            }
        }
        .accessibilityElement(children: .combine)
    }
}
