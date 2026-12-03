import Foundation

/// What the screen is doing. One value instead of a handful of flags, so combinations that make no
/// sense, such as purchasing while an error is on screen, cannot be written down.
enum PaywallState: Equatable {
    case idle
    case purchasing
    case restoring
    case subscribed(SubscriptionSource)
    case failed(PaywallFailure)
}

enum SubscriptionSource: Equatable {
    case purchase(Plan)
    case restore
}

/// A request that went wrong, worded for the user.
struct PaywallFailure: Equatable {
    enum Action: Equatable {
        case purchase
        case restore
    }

    let action: Action
    let title: String
    let message: String
    /// False when trying again cannot help, as when there is nothing to restore.
    let canRetry: Bool

    static func purchase(_ error: any Error) -> PaywallFailure {
        PaywallFailure(action: .purchase, title: "Purchase failed", message: message(for: error), canRetry: true)
    }

    static func restore(_ error: any Error) -> PaywallFailure {
        PaywallFailure(action: .restore, title: "Restore failed", message: message(for: error), canRetry: true)
    }

    static let nothingToRestore = PaywallFailure(
        action: .restore,
        title: "Nothing to restore",
        message: "We couldn't find a previous purchase for this Apple ID.",
        canRetry: false
    )

    private static func message(for error: any Error) -> String {
        (error as? LocalizedError)?.errorDescription ?? "Something went wrong. Please try again."
    }
}

/// The alert on screen, if any. The mockup has no designs for these states, so they use the
/// system alert.
enum PaywallAlert: Equatable {
    case failure(PaywallFailure)
    case subscribed(SubscriptionSource)
    /// The close button's stub: this one-screen app has no screen to go back to.
    case closed

    var title: String {
        switch self {
        case .failure(let failure):
            failure.title
        case .subscribed(.purchase(let plan)):
            plan.hasFreeTrial ? "Your free trial has started" : "Welcome to Premium Bricks"
        case .subscribed(.restore):
            "Purchases restored"
        case .closed:
            "Paywall closed"
        }
    }

    var message: String {
        switch self {
        case .failure(let failure):
            failure.message
        case .subscribed(.purchase(let plan)):
            if let days = plan.freeTrialDays {
                "Enjoy \(days) days of Premium Bricks. You can cancel anytime in Settings."
            } else {
                "Your \(plan.title) plan is active."
            }
        case .subscribed(.restore):
            "Your subscription is active again."
        case .closed:
            "In the full app this returns to the previous screen. This demo shows the paywall again."
        }
    }
}
