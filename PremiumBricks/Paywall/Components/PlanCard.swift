import SwiftUI

/// One subscription option. The selected card has a blue border and a filled check.
struct PlanCard: View {
    let plan: Plan
    let isSelected: Bool
    let action: () -> Void

    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @ScaledMetric(relativeTo: .headline) private var selectorSize: CGFloat = 24
    @ScaledMetric(relativeTo: .caption2) private var badgeFontSize: CGFloat = 10
    @ScaledMetric(relativeTo: .caption2) private var badgeLineHeight: CGFloat = 14
    @ScaledMetric(relativeTo: .footnote) private var dividerHeight: CGFloat = 15

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Image(isSelected ? "SelectorChecked" : "SelectorEmpty")
                    .resizable()
                    .frame(width: selectorSize, height: selectorSize)
                VStack(alignment: .leading, spacing: 2) {
                    // At large text sizes the badge moves under the title instead of breaking the word.
                    ViewThatFits(in: .horizontal) {
                        HStack(spacing: 8) { titleRow }
                        VStack(alignment: .leading, spacing: 4) { titleRow }
                    }
                    details
                    // At accessibility text sizes the price moves under the details: next to them it
                    // would leave the title too little room and push the card off the screen.
                    if dynamicTypeSize.isAccessibilitySize {
                        price
                    }
                }
                Spacer(minLength: 8)
                if !dynamicTypeSize.isAccessibilitySize {
                    price
                }
            }
            .foregroundStyle(Palette.primaryText)
            .padding(12)
            .background(.white, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(Palette.accent, lineWidth: 2)
                    .opacity(isSelected ? 1 : 0)
            }
            .opacity(isEnabled ? 1 : 0.6)
        }
        .buttonStyle(PressedOpacityStyle())
        .accessibilityLabel(accessibilityText)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityIdentifier("plan.\(plan.period.rawValue)")
    }

    private var price: some View {
        Text(plan.price)
            .font(.headline)
            .lineHeight(22, for: .headline)
    }

    @ViewBuilder
    private var titleRow: some View {
        Text(plan.title)
            .font(.headline)
            .lineHeight(22, for: .headline)
        if let badge = plan.badge {
            badgeLabel(badge)
        }
    }

    private func badgeLabel(_ text: String) -> some View {
        Text(text.uppercased())
            .font(.system(size: badgeFontSize, weight: .semibold))
            .foregroundStyle(.white)
            .frame(minHeight: badgeLineHeight)
            .padding(.horizontal, 8)
            .padding(.vertical, 2)
            .background(Palette.success, in: RoundedRectangle(cornerRadius: 6, style: .continuous))
            // A badge broken over two lines reads badly; the title next to it gives way instead.
            .fixedSize()
    }

    /// The grey line under the title, its parts split by a thin vertical line. When they do not fit on
    /// one line, they stack.
    private var details: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 8) {
                ForEach(Array(plan.priceDetails.enumerated()), id: \.offset) { index, part in
                    if index > 0 {
                        Rectangle()
                            .frame(width: 1, height: dividerHeight)
                    }
                    Text(part)
                        .lineHeight(18, for: .footnote)
                }
            }
            VStack(alignment: .leading, spacing: 0) {
                ForEach(plan.priceDetails, id: \.self) { part in
                    Text(part)
                        .lineHeight(18, for: .footnote)
                }
            }
        }
        .font(.footnote)
        .foregroundStyle(Palette.secondaryText)
    }

    /// VoiceOver reads the card as one element: the title and price first, the badge last.
    private var accessibilityText: String {
        ([plan.title, plan.price] + plan.priceDetails + [plan.badge].compactMap { $0 })
            .joined(separator: ", ")
    }
}
