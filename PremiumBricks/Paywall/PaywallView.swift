import SwiftUI

/// The paywall from the mockup. Figma has it twice, as Paywall 1 and Paywall 2, which differ only in
/// the selected plan.
///
/// The photo, the title and the benefits scroll; the plans, the purchase button and the links stay
/// pinned to the bottom, so the purchase button is on screen even on an iPhone SE. On a 390 x 844 pt
/// iPhone nothing scrolls and the screen matches the mockup.
struct PaywallView: View {
    @ObservedObject var viewModel: PaywallViewModel
    /// The stub store. Debug builds put a menu on the purchase button that decides how the next
    /// purchase ends, so the error and the cancellation can be reached in the running app.
    var debugStore: MockPurchaseService?

    @State private var openedLink: LegalLink?
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        ZStack(alignment: .topTrailing) {
            Palette.background
                .ignoresSafeArea()
            layout
                .ignoresSafeArea()
            closeButton
        }
        .alert(
            viewModel.alert?.title ?? "",
            isPresented: $viewModel.isAlertPresented,
            presenting: viewModel.alert
        ) { alert in
            if case .failure(let failure) = alert, failure.canRetry {
                Button("Try Again") {
                    Task { await viewModel.retry(failure) }
                }
                Button("Cancel", role: .cancel) {}
            } else {
                Button("OK", role: .cancel) {}
            }
        } message: { alert in
            Text(alert.message)
        }
        .sheet(item: $openedLink) { link in
            SafariView(url: link.url)
                .ignoresSafeArea()
        }
        .dynamicTypeSize(...DynamicTypeSize.accessibility3)
    }

    /// At accessibility text sizes the pinned part would not fit on the screen, so there it scrolls
    /// with the rest.
    private var pinsPurchaseSection: Bool {
        !dynamicTypeSize.isAccessibilitySize
    }

    private var layout: some View {
        VStack(spacing: 0) {
            GeometryReader { viewport in
                ScrollView(.vertical, showsIndicators: false) {
                    VStack(spacing: 0) {
                        Spacer(minLength: Layout.titleTop * viewport.size.width / Layout.designWidth)
                        header
                            .padding(.bottom, 24)
                        if !pinsPurchaseSection {
                            purchaseSection
                        }
                    }
                    // Full width, so the column is centred; taller screens push the text down to the
                    // pinned part, as the mockup does.
                    .frame(maxWidth: .infinity, minHeight: viewport.size.height)
                    .background(alignment: .top) {
                        HeroHeader(width: viewport.size.width)
                    }
                }
                .bounceOnlyWhenScrollable()
                .fadingBottomEdge(pinsPurchaseSection)
            }
            if pinsPurchaseSection {
                // Its whole height: otherwise the stack splits the screen with the scroll view and
                // squeezes the plans at large text sizes until their text is cut off.
                purchaseSection
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var header: some View {
        VStack(spacing: 20) {
            VStack(spacing: 4) {
                Text("Premium Bricks")
                    .font(.title2.bold())
                    .foregroundStyle(Palette.title)
                    .lineHeight(28, for: .title2)
                    .accessibilityAddTraits(.isHeader)
                Text("A curated crate of LEGO pieces, delivered to your door every month.")
                    .font(.subheadline)
                    .foregroundStyle(Palette.secondaryText)
                    .lineHeight(20, for: .subheadline)
                    // Narrower than the column, so the line breaks after "delivered" as in the mockup.
                    .frame(maxWidth: 300)
            }
            .multilineTextAlignment(.center)
            .frame(maxWidth: 334)

            VStack(alignment: .leading, spacing: 12) {
                ForEach(Feature.all) { feature in
                    FeatureRow(feature: feature)
                }
            }
        }
        .padding(.horizontal, 16)
    }

    private var purchaseSection: some View {
        // 16 pt in the mockup, less the 9 pt the taller links take above their text.
        VStack(spacing: 7) {
            VStack(spacing: 12) {
                VStack(spacing: 8) {
                    ForEach(viewModel.plans) { plan in
                        PlanCard(plan: plan, isSelected: plan == viewModel.selectedPlan) {
                            withAnimation(.easeInOut(duration: 0.2)) {
                                viewModel.select(plan)
                            }
                        }
                    }
                }
                .disabled(!viewModel.canChangeSelection)

                VStack(spacing: 6) {
                    purchaseButton
                    Text("Auto-renews at the price above until canceled in Settings\nCancel at least 24h before renewal.")
                        .font(.caption)
                        .foregroundStyle(Palette.secondaryText)
                        .lineHeight(16, for: .caption1)
                        .multilineTextAlignment(.center)
                }
            }
            .padding(.horizontal, 16)

            links
        }
        .padding(.bottom, Layout.bottomPadding)
    }

    private var purchaseButton: some View {
        PurchaseButton(title: viewModel.purchaseTitle, phase: purchasePhase) {
            Task { await viewModel.purchase() }
        }
        .disabled(!viewModel.canPurchase)
        #if DEBUG
        .contextMenu { debugMenu }
        #endif
    }

    private var purchasePhase: PurchaseButton.Phase {
        switch viewModel.state {
        case .purchasing: .working
        case .subscribed: .subscribed
        case .idle, .restoring, .failed: .ready
        }
    }

    private var links: some View {
        // At accessibility text sizes the three links no longer fit side by side, so they stack.
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: 0))
            : AnyLayout(HStackLayout(spacing: 8))
        return layout {
            FooterLink("Restore Purchases", isWorking: viewModel.state == .restoring) {
                Task { await viewModel.restore() }
            }
            .disabled(!viewModel.canRestore)
            .accessibilityIdentifier("restoreButton")

            FooterLink("Terms of Use") { openedLink = .terms }
            FooterLink("Privacy Policy") { openedLink = .privacy }
        }
        .disabled(viewModel.isBusy)
        .padding(.horizontal, 16)
    }

    private var closeButton: some View {
        Button {
            viewModel.close()
        } label: {
            Image("CloseButton")
                .resizable()
                .frame(width: 32, height: 32)
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(PressedOpacityStyle())
        // 16 pt from the screen edge to the circle, as in the mockup.
        .padding(.trailing, 10)
        .disabled(!viewModel.canClose)
        .opacity(viewModel.canClose ? 1 : 0.5)
        .accessibilityLabel("Close")
        .accessibilityIdentifier("closeButton")
    }

    #if DEBUG
    @ViewBuilder
    private var debugMenu: some View {
        if let store = debugStore {
            Section("Simulate the next purchase") {
                Button("Next purchase succeeds") { store.nextPurchase = .success }
                Button("Next purchase fails") { store.nextPurchase = .failure }
                Button("Next purchase is cancelled") { store.nextPurchase = .cancellation }
            }
        }
    }
    #endif
}

/// Numbers from the mockup's 390 x 844 pt frame.
private enum Layout {
    static let designWidth: CGFloat = 390
    /// Where the title starts in the mockup; it overlaps the faded bottom of the photo.
    static let titleTop: CGFloat = 221
    /// From the bottom of the links' 44 pt tap areas to the bottom of the screen.
    static let bottomPadding: CGFloat = 16
}

private extension View {
    /// A screen that fits does not bounce. The modifier exists from iOS 16.4; earlier versions bounce.
    @ViewBuilder
    func bounceOnlyWhenScrollable() -> some View {
        if #available(iOS 16.4, *) {
            scrollBounceBehavior(.basedOnSize)
        } else {
            self
        }
    }

    /// Fades the last 24 pt, so text that scrolls under the pinned part does not end in a hard cut.
    /// When nothing scrolls, those 24 pt are the empty gap above the plans.
    @ViewBuilder
    func fadingBottomEdge(_ isOn: Bool) -> some View {
        if isOn {
            mask {
                VStack(spacing: 0) {
                    Rectangle()
                    LinearGradient(colors: [.black, .clear], startPoint: .top, endPoint: .bottom)
                        .frame(height: 24)
                }
            }
        } else {
            self
        }
    }
}

#Preview {
    let store = MockPurchaseService()
    PaywallView(viewModel: PaywallViewModel(store: store), debugStore: store)
}
