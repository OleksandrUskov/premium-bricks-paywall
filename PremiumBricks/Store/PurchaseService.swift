import Foundation

/// What the paywall needs from a store. The app ships `MockPurchaseService`; a StoreKit 2 version
/// would conform to the same protocol, and nothing on the screen would change.
@MainActor
protocol PurchaseService: AnyObject {
    func purchase(_ plan: Plan) async throws -> PurchaseResult
    func restorePurchases() async throws -> RestoreResult
}

/// As in StoreKit, a user who closes the payment sheet is a result, not an error.
enum PurchaseResult: Equatable, Sendable {
    case purchased
    case cancelled
}

enum RestoreResult: Equatable, Sendable {
    case restored
    case nothingToRestore
}

enum StoreError: LocalizedError, Equatable, Sendable {
    case network

    var errorDescription: String? {
        switch self {
        case .network:
            "We couldn't reach the App Store. Check your connection and try again."
        }
    }
}
