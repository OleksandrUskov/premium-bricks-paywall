import SwiftUI

/// The feedback a system button gives: a custom-drawn button dims while a finger is on it.
struct PressedOpacityStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}
