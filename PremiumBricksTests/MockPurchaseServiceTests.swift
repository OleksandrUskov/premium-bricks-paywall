import Testing
@testable import PremiumBricks

/// The stub the running app uses. The demo's states depend on these rules, so they are tested too.
@MainActor
struct MockPurchaseServiceTests {
    private let store = MockPurchaseService(delay: .zero)

    @Test func aChosenFailureAppliesToOnePurchaseOnly() async throws {
        store.nextPurchase = .failure

        await #expect(throws: StoreError.network) {
            try await store.purchase(.monthly)
        }
        #expect(try await store.purchase(.monthly) == .purchased)
    }

    @Test func restoreFindsOnlyWhatWasBoughtInThisLaunch() async throws {
        #expect(try await store.restorePurchases() == .nothingToRestore)

        _ = try await store.purchase(.yearly)

        #expect(try await store.restorePurchases() == .restored)
    }

    @Test func cancellingIsAResultAndBuysNothing() async throws {
        store.nextPurchase = .cancellation

        #expect(try await store.purchase(.monthly) == .cancelled)
        #expect(try await store.restorePurchases() == .nothingToRestore)
    }
}
