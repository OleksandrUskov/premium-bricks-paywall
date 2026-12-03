import Testing
@testable import PremiumBricks

@MainActor
@Suite(.timeLimit(.minutes(1)))
struct PaywallViewModelTests {
    private let store: ControlledStore
    private let viewModel: PaywallViewModel

    init() {
        store = ControlledStore()
        viewModel = PaywallViewModel(store: store)
    }

    @Test func startsOnTheMonthlyTrial() {
        #expect(viewModel.selectedPlan == .monthly)
        #expect(viewModel.purchaseTitle == "Start Free Trial")
        #expect(viewModel.state == .idle)
        #expect(viewModel.alert == nil)
        #expect(viewModel.canPurchase && viewModel.canRestore && viewModel.canClose && viewModel.canChangeSelection)
    }

    @Test func yearlyContinuesWithoutATrial() {
        viewModel.select(.yearly)

        #expect(viewModel.selectedPlan == .yearly)
        #expect(viewModel.purchaseTitle == "Continue")
    }

    @Test func purchaseShowsLoadingThenSuccess() async {
        let purchase = Task { await viewModel.purchase() }
        await store.waitForRequest()

        #expect(viewModel.state == .purchasing)
        #expect(viewModel.isBusy)
        #expect(!viewModel.canPurchase && !viewModel.canRestore && !viewModel.canClose && !viewModel.canChangeSelection)
        #expect(viewModel.alert == nil)

        store.finishPurchase(with: .success(.purchased))
        await purchase.value

        #expect(viewModel.state == .subscribed(.purchase(.monthly)))
        #expect(viewModel.alert == .subscribed(.purchase(.monthly)))
        #expect(viewModel.alert?.title == "Your free trial has started")
        #expect(store.purchaseCalls == [.monthly])
    }

    @Test func dismissingTheSuccessAlertKeepsTheSubscription() async {
        viewModel.select(.yearly)
        let purchase = Task { await viewModel.purchase() }
        await store.waitForRequest()
        store.finishPurchase(with: .success(.purchased))
        await purchase.value

        #expect(viewModel.alert?.title == "Welcome to Premium Bricks")
        #expect(viewModel.alert?.message == "Your Yearly plan is active.")

        viewModel.isAlertPresented = false

        #expect(viewModel.alert == nil)
        #expect(viewModel.isSubscribed)
        #expect(!viewModel.canPurchase && !viewModel.canRestore && !viewModel.canChangeSelection)
        #expect(viewModel.canClose)
    }

    @Test func tapsWhileARequestRunsAreIgnored() async {
        let purchase = Task { await viewModel.purchase() }
        await store.waitForRequest()

        viewModel.select(.yearly)
        await viewModel.purchase()
        await viewModel.restore()
        viewModel.close()

        #expect(viewModel.selectedPlan == .monthly)
        #expect(store.purchaseCalls.count == 1)
        #expect(store.restoreCalls == 0)
        #expect(viewModel.alert == nil)

        store.finishPurchase(with: .success(.purchased))
        await purchase.value
    }

    @Test func failedPurchaseShowsAnErrorThatCanBeRetried() async {
        let purchase = Task { await viewModel.purchase() }
        await store.waitForRequest()
        store.finishPurchase(with: .failure(StoreError.network))
        await purchase.value

        guard case .failure(let failure) = viewModel.alert else {
            Issue.record("Expected an error alert, got \(String(describing: viewModel.alert))")
            return
        }
        #expect(failure.title == "Purchase failed")
        #expect(failure.message == StoreError.network.errorDescription)
        #expect(failure.canRetry)

        let retry = Task { await viewModel.retry(failure) }
        await store.waitForRequest()
        #expect(viewModel.state == .purchasing)
        store.finishPurchase(with: .success(.purchased))
        await retry.value

        #expect(viewModel.state == .subscribed(.purchase(.monthly)))
        #expect(store.purchaseCalls == [.monthly, .monthly])
    }

    /// SwiftUI may close the alert before or after it runs the alert's button. Either way the retry
    /// has to happen and the screen must not get stuck.
    @Test(arguments: [true, false])
    func retryWorksWhicheverWayTheAlertCloses(alertClosesFirst: Bool) async {
        let purchase = Task { await viewModel.purchase() }
        await store.waitForRequest()
        store.finishPurchase(with: .failure(StoreError.network))
        await purchase.value
        guard case .failure(let failure) = viewModel.alert else {
            Issue.record("Expected an error alert")
            return
        }

        if alertClosesFirst {
            viewModel.isAlertPresented = false
        }
        let retry = Task { await viewModel.retry(failure) }
        await store.waitForRequest()
        if !alertClosesFirst {
            viewModel.isAlertPresented = false
        }

        #expect(viewModel.state == .purchasing)
        store.finishPurchase(with: .success(.purchased))
        await retry.value
        #expect(viewModel.state == .subscribed(.purchase(.monthly)))
    }

    @Test func cancelledPurchaseReturnsQuietly() async {
        let purchase = Task { await viewModel.purchase() }
        await store.waitForRequest()
        store.finishPurchase(with: .success(.cancelled))
        await purchase.value

        #expect(viewModel.state == .idle)
        #expect(viewModel.alert == nil)
        #expect(viewModel.canPurchase)
    }

    @Test func nothingToRestoreIsAnErrorWithoutRetry() async {
        let restore = Task { await viewModel.restore() }
        await store.waitForRequest()

        #expect(viewModel.state == .restoring)
        #expect(!viewModel.canPurchase && !viewModel.canChangeSelection)

        store.finishRestore(with: .success(.nothingToRestore))
        await restore.value

        #expect(viewModel.alert == .failure(.nothingToRestore))
        #expect(viewModel.alert?.title == "Nothing to restore")

        viewModel.isAlertPresented = false
        #expect(viewModel.state == .idle)
        #expect(viewModel.alert == nil)
    }

    @Test func restoreFindsASubscription() async {
        let restore = Task { await viewModel.restore() }
        await store.waitForRequest()
        store.finishRestore(with: .success(.restored))
        await restore.value

        #expect(viewModel.state == .subscribed(.restore))
        #expect(viewModel.alert?.title == "Purchases restored")
    }

    @Test func failedRestoreCanBeRetried() async {
        let restore = Task { await viewModel.restore() }
        await store.waitForRequest()
        store.finishRestore(with: .failure(StoreError.network))
        await restore.value

        guard case .failure(let failure) = viewModel.alert else {
            Issue.record("Expected an error alert")
            return
        }
        #expect(failure.title == "Restore failed")
        #expect(failure.canRetry)

        let retry = Task { await viewModel.retry(failure) }
        await store.waitForRequest()
        store.finishRestore(with: .success(.restored))
        await retry.value

        #expect(store.restoreCalls == 2)
        #expect(viewModel.state == .subscribed(.restore))
    }

    @Test func closingShowsTheStubAndStartsOver() {
        viewModel.select(.yearly)
        viewModel.close()

        #expect(viewModel.alert == .closed)

        viewModel.isAlertPresented = false

        #expect(viewModel.alert == nil)
        #expect(viewModel.state == .idle)
        #expect(viewModel.selectedPlan == .monthly)
    }
}
