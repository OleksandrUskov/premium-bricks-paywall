import Foundation

/// One line of the benefits list. The icon names an image in the asset catalog, taken from the
/// mockup with its tinted square.
struct Feature: Identifiable {
    let icon: String
    let title: String
    let subtitle: String

    var id: String { title }
}

extension Feature {
    static let all: [Feature] = [
        Feature(icon: "FeaturePieces", title: "500+ curated pieces", subtitle: "Hand-picked for each build set"),
        Feature(icon: "FeatureShipping", title: "Free shipping, monthly", subtitle: "New crate at your door every month"),
        Feature(icon: "FeatureGuides", title: "Exclusive build guides", subtitle: "Step-by-step in the companion app"),
        Feature(icon: "FeatureCancel", title: "Cancel anytime", subtitle: "No questions, no fees"),
    ]
}
