import SwiftUI

@main
struct PremiumBricksApp: App {
    private let store: MockPurchaseService
    @StateObject private var viewModel: PaywallViewModel

    init() {
        // The UI test launches with `-mockStoreDelay 3`, so the loading state stays on screen long
        // enough to check. Launch arguments of this form land in UserDefaults; a normal launch reads 0.
        let delay = UserDefaults.standard.double(forKey: "mockStoreDelay")
        let store = delay > 0 ? MockPurchaseService(delay: .seconds(delay)) : MockPurchaseService()
        self.store = store
        _viewModel = StateObject(wrappedValue: PaywallViewModel(store: store))
    }

    var body: some Scene {
        WindowGroup {
            PaywallView(viewModel: viewModel, debugStore: store)
        }
    }
}
