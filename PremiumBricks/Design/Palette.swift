import SwiftUI

/// The mockup's colours. Some of them equal system colours in light mode (#F2F2F7 is
/// systemGroupedBackground, #007AFF systemBlue, #34C759 systemGreen). The app is light only, so fixed
/// values keep the screen the same as the mockup on every iOS version.
enum Palette {
    static let background = Color(rgb: 0xF2F2F7)
    static let heroBackground = Color(rgb: 0xFDFDFD)
    static let title = Color(rgb: 0x212121)
    static let featureTitle = Color.black
    static let primaryText = Color(rgb: 0x0C0C0D)
    static let secondaryText = Color(rgb: 0x767C89)
    static let accent = Color(rgb: 0x007AFF)
    static let success = Color(rgb: 0x34C759)
}

extension Color {
    /// A colour from a hex value such as 0x007AFF, in sRGB, as the mockup gives it.
    init(rgb: UInt32) {
        self.init(
            .sRGB,
            red: Double((rgb >> 16) & 0xFF) / 255,
            green: Double((rgb >> 8) & 0xFF) / 255,
            blue: Double(rgb & 0xFF) / 255
        )
    }
}
