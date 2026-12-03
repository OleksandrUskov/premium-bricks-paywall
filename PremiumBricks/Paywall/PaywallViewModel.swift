import Foundation

/// The paywall's logic, kept out of the view so it can be tested without a screen.
///
/// An `ObservableObject` rather than `@Observable`, because the app supports iOS 16 and the
/// Observation framework starts at iOS 17.
@MainActor
final class PaywallViewModel: ObservableObject {
    let plans: [Plan]
    @Published private(set) var selectedPlan: Plan
    @Published private(set) var state: PaywallState = .idle
    /// Alerts that are not errors: a purchase or restore that worked, and the close button's stub.
    @Published private var notice: PaywallAlert?

    private let store: any PurchaseService
    private let initialPlan: Plan

    /// Monthly is selected at launch, as on the mockup's first screen.
    init(store: any PurchaseService, plans: [Plan] = Plan.all, initialPlan: Plan = .monthly) {
        self.store = store
        self.plans = plans
        self.initialPlan = initialPlan
        selectedPlan = initialPlan
    }

    // MARK: What the screen shows

    var isBusy: Bool {
        state == .purchasing || state == .restoring
    }

    var isSubscribed: Bool {
        if case .subscribed = state { true } else { false }
    }

    var canChangeSelection: Bool { !isBusy && !isSubscribed }
    var canPurchase: Bool { !isBusy && !isSubscribed }
    var canRestore: Bool { !isBusy && !isSubscribed }
    var canClose: Bool { !isBusy }

    /// The mockup's two screens: the plan with a trial starts it, the other one continues.
    var purchaseTitle: String {
        selectedPlan.hasFreeTrial ? "Start Free Trial" : "Continue"
    }

    var alert: PaywallAlert? {
        if case .failed(let failure) = state { .failure(failure) } else { notice }
    }

    /// The alert's binding. SwiftUI sets it to false when the user closes the alert.
    var isAlertPresented: Bool {
        get { alert != nil }
        set { if !newValue { dismissAlert() } }
    }

    // MARK: Actions

    func select(_ plan: Plan) {
        guard canChangeSelection else { return }
        selectedPlan = plan
    }

    func purchase() async {
        guard canPurchase else { return }
        let plan = selectedPlan
        notice = nil
        state = .purchasing
        do {
            switch try await store.purchase(plan) {
            case .purchased:
                state = .subscribed(.purchase(plan))
                notice = .subscribed(.purchase(plan))
            case .cancelled:
                state = .idle
            }
        } catch {
            state = .failed(.purchase(error))
        }
    }

    func restore() async {
        guard canRestore else { return }
        notice = nil
        state = .restoring
        do {
            switch try await store.restorePurchases() {
            case .restored:
                state = .subscribed(.restore)
                notice = .subscribed(.restore)
            case .nothingToRestore:
                state = .failed(.nothingToRestore)
            }
        } catch {
            state = .failed(.restore(error))
        }
    }

    /// Runs the failed request again. It takes the failure from the alert instead of reading `state`:
    /// SwiftUI may close the alert, which sets `state` back to idle, before or after it runs the
    /// alert's button, and both orders have to work.
    func retry(_ failure: PaywallFailure) async {
        switch failure.action {
        case .purchase: await purchase()
        case .restore: await restore()
        }
    }

    /// The close button. A real app would dismiss the paywall; this one has nowhere to go back to.
    func close() {
        guard canClose else { return }
        print("PaywallViewModel: close tapped")
        notice = .closed
    }

    func dismissAlert() {
        if case .failed = state {
            state = .idle
        } else if notice == .closed {
            notice = nil
            reopen()
        } else {
            notice = nil
        }
    }

    /// The demo's stand-in for opening the paywall again after it was closed.
    private func reopen() {
        state = .idle
        selectedPlan = initialPlan
    }
}
