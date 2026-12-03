import Foundation

/// Stands in for StoreKit, as the task allows. Each call waits like a network request; a purchase
/// then succeeds, fails or is cancelled as `nextPurchase` says, and a restore finds a subscription
/// only once something was bought in this launch.
@MainActor
final class MockPurchaseService: PurchaseService {
    enum Outcome: Sendable {
        case success
        case failure
        case cancellation
    }

    /// The outcome of the next purchase only. It goes back to `.success` afterwards, so a failed
    /// purchase can be retried. Debug builds set it from a menu: long-press the purchase button.
    var nextPurchase: Outcome = .success
    private(set) var hasActiveSubscription = false
    private let delay: Duration

    init(delay: Duration = .seconds(1.5)) {
        self.delay = delay
    }

    func purchase(_ plan: Plan) async throws -> PurchaseResult {
        let outcome = nextPurchase
        nextPurchase = .success
        try await Task.sleep(for: delay)
        print("MockPurchaseService: purchase of \(plan.title) -> \(outcome)")
        switch outcome {
        case .success:
            hasActiveSubscription = true
            return .purchased
        case .cancellation:
            return .cancelled
        case .failure:
            throw StoreError.network
        }
    }

    func restorePurchases() async throws -> RestoreResult {
        try await Task.sleep(for: delay)
        let result: RestoreResult = hasActiveSubscription ? .restored : .nothingToRestore
        print("MockPurchaseService: restore -> \(result)")
        return result
    }
}
