import SwiftUI

/// The big blue button. While a purchase runs it shows a spinner, and after one it turns green.
struct PurchaseButton: View {
    enum Phase: Equatable {
        case ready
        case working
        case subscribed
    }

    let title: String
    let phase: Phase
    let action: () -> Void

    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        Button(action: action) {
            label
                .font(.headline)
                .lineHeight(22, for: .headline)
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .padding(.horizontal, 40)
                .background(background, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .buttonStyle(PressedOpacityStyle())
        .accessibilityLabel(accessibilityText)
        .accessibilityIdentifier("purchaseButton")
    }

    @ViewBuilder
    private var label: some View {
        switch phase {
        case .ready:
            Text(title)
        case .working:
            // The hidden title keeps the button's height, so nothing under it moves.
            Text(title)
                .hidden()
                .overlay {
                    ProgressView()
                        .tint(.white)
                }
        case .subscribed:
            Label("Subscribed", systemImage: "checkmark")
        }
    }

    private var background: Color {
        switch phase {
        case .subscribed: Palette.success
        case .working: Palette.accent
        case .ready: isEnabled ? Palette.accent : Palette.accent.opacity(0.5)
        }
    }

    private var accessibilityText: String {
        switch phase {
        case .ready: title
        case .working: "Purchasing"
        case .subscribed: "Subscribed"
        }
    }
}
