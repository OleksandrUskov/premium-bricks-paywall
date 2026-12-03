import Testing
@testable import PremiumBricks

/// A store that answers only when the test says so, so a test can look at the screen's state while a
/// request is still running.
@MainActor
final class ControlledStore: PurchaseService {
    private(set) var purchaseCalls: [Plan] = []
    private(set) var restoreCalls = 0

    private var pendingPurchase: CheckedContinuation<PurchaseResult, any Error>?
    private var pendingRestore: CheckedContinuation<RestoreResult, any Error>?
    private var requestWaiters: [CheckedContinuation<Void, Never>] = []

    func purchase(_ plan: Plan) async throws -> PurchaseResult {
        purchaseCalls.append(plan)
        return try await withCheckedThrowingContinuation { continuation in
            pendingPurchase = continuation
            wakeRequestWaiters()
        }
    }

    func restorePurchases() async throws -> RestoreResult {
        restoreCalls += 1
        return try await withCheckedThrowingContinuation { continuation in
            pendingRestore = continuation
            wakeRequestWaiters()
        }
    }

    /// Returns once the view model has asked for something and is waiting for the answer.
    func waitForRequest() async {
        guard pendingPurchase == nil, pendingRestore == nil else { return }
        await withCheckedContinuation { requestWaiters.append($0) }
    }

    func finishPurchase(with result: Result<PurchaseResult, any Error>) {
        guard let continuation = pendingPurchase else {
            Issue.record("No purchase is waiting for an answer")
            return
        }
        pendingPurchase = nil
        continuation.resume(with: result)
    }

    func finishRestore(with result: Result<RestoreResult, any Error>) {
        guard let continuation = pendingRestore else {
            Issue.record("No restore is waiting for an answer")
            return
        }
        pendingRestore = nil
        continuation.resume(with: result)
    }

    private func wakeRequestWaiters() {
        let waiters = requestWaiters
        requestWaiters.removeAll()
        for waiter in waiters {
            waiter.resume()
        }
    }
}
