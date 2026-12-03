import SwiftUI

/// A text link under the purchase button: Restore Purchases, Terms of Use, Privacy Policy.
///
/// The mockup draws these 26 pt tall. Here each one is 44 pt, the smallest tap target Apple
/// recommends, and the screen takes the extra 18 pt out of the gaps around the row, so the text sits
/// where the mockup has it.
struct FooterLink: View {
    private let title: String
    private let isWorking: Bool
    private let action: () -> Void

    @Environment(\.isEnabled) private var isEnabled

    init(_ title: String, isWorking: Bool = false, action: @escaping () -> Void) {
        self.title = title
        self.isWorking = isWorking
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            Text(title)
                .opacity(isWorking ? 0 : 1)
                .overlay {
                    if isWorking {
                        ProgressView()
                    }
                }
                .font(.footnote)
                .foregroundStyle(Palette.accent)
                .padding(.horizontal, 8)
                .frame(minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(PressedOpacityStyle())
        .opacity(isEnabled || isWorking ? 1 : 0.5)
        .accessibilityLabel(title)
        .accessibilityValue(isWorking ? "In progress" : "")
    }
}
