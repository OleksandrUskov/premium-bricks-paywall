import SwiftUI

/// The photo of the three models at the top, fading into the background at the bottom.
///
/// The numbers are the mockup's at 390 pt wide and scale with the screen width. The photo's position
/// was matched to Figma's render of the frame: the layer data Figma reports for it disagrees with
/// that render.
struct HeroHeader: View {
    let width: CGFloat

    var body: some View {
        let scale = width / 390
        Palette.heroBackground
            .frame(width: width, height: 270 * scale)
            .overlay(alignment: .topLeading) {
                // The photo is 4:3. Both sides are set: with the width alone it would be fitted into
                // the 270 pt height the header offers and come out smaller.
                Image("HeroImage")
                    .resizable()
                    .frame(width: 392 * scale, height: 294 * scale)
                    .offset(x: -3 * scale, y: -31 * scale)
            }
            .overlay(alignment: .top) {
                LinearGradient(
                    stops: [
                        .init(color: Palette.background.opacity(0), location: 0),
                        .init(color: Palette.background, location: 0.49),
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .frame(height: 142 * scale)
                .offset(y: 176 * scale)
            }
            .clipped()
            .accessibilityHidden(true)
    }
}
