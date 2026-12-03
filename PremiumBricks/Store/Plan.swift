import Foundation

/// A subscription the paywall sells. The prices are fixed: StoreKit is out of scope for this task,
/// so nothing loads them from the App Store.
struct Plan: Identifiable, Hashable, Sendable {
    enum Period: String, Sendable {
        case yearly
        case monthly
    }

    let period: Period
    let title: String
    let price: String
    /// The grey line under the title; its parts are separated by a thin divider.
    let priceDetails: [String]
    let badge: String?
    let freeTrialDays: Int?

    var id: Period { period }
    var hasFreeTrial: Bool { freeTrialDays != nil }
}

extension Plan {
    /// "Save 30%" is the mockup's figure. Against 12 x $14.99 = $179.88 a year, $129.99 saves 27.7%;
    /// the README lists this among the assumptions.
    static let yearly = Plan(
        period: .yearly,
        title: "Yearly",
        price: "$129.99",
        priceDetails: ["$10.83 / month", "Save 30%"],
        badge: "Best value",
        freeTrialDays: nil
    )

    static let monthly = Plan(
        period: .monthly,
        title: "Monthly",
        price: "$14.99",
        priceDetails: ["7-day free trial, then billed monthly"],
        badge: nil,
        freeTrialDays: 7
    )

    /// In the mockup's order.
    static let all: [Plan] = [.yearly, .monthly]
}
