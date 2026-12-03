# Premium Bricks paywall

A one-screen SwiftUI paywall built from the NGN Tech test-task mockup. iOS 16+, Xcode 26, no third-party
dependencies. There is no StoreKit: a stub store imitates purchases, so every state can be shown on a simulator.

<p>
  <img src="docs/screenshots/monthly.png" width="220" alt="The paywall with the Monthly plan selected">
  <img src="docs/screenshots/yearly.png" width="220" alt="The paywall with the Yearly plan selected">
</p>

## Run it

1. Open `PremiumBricks.xcodeproj` in Xcode 26.
2. Choose the `PremiumBricks` scheme and any iPhone simulator, then press Cmd+R. The paywall is the screen the
   app opens with.
3. Cmd+U runs the tests: unit tests for the view model and the stub store, and a UI test that walks the running
   app through every state.

From the command line (use any simulator you have):

```sh
xcodebuild test -project PremiumBricks.xcodeproj -scheme PremiumBricks \
  -destination 'platform=iOS Simulator,name=iPhone 16e'
```

## Every state, and how to reach it

| State | How to see it |
|---|---|
| **Loading** | Tap **Start Free Trial**, or **Continue** on Yearly. The stub store takes 1.5 s and the button shows a spinner. |
| **Disabled** | While a request runs, the plans, the links and the close button are disabled. After a purchase the button turns green (**Subscribed**), and the plans and Restore stay disabled. |
| **Success** | Let a purchase finish: "Your free trial has started" for Monthly, "Welcome to Premium Bricks" for Yearly. |
| **Error with a retry** | Long-press the purchase button, choose **Next purchase fails** (a menu in Debug builds), then tap the button. The alert offers **Try Again**. |
| **Error without a retry** | Tap **Restore Purchases** before buying anything: "Nothing to restore". |
| **Cancelled** | Long-press, choose **Next purchase is cancelled**, tap the button. The screen goes back to idle without an alert, as when a user closes the App Store sheet. |
| **Restored** | Buy a plan, close the paywall with the X, then tap **Restore Purchases**. |
| **Terms of Use, Privacy Policy** | Open in a Safari sheet inside the app. |
| **Close** | A real app would leave the paywall. Here an alert says so, and the paywall starts over. |

`PaywallStatesUITests` makes this whole walk and keeps a screenshot of each state in the test report.

<p>
  <img src="docs/screenshots/loading.png" width="160" alt="Loading: a spinner in the button, everything else disabled">
  <img src="docs/screenshots/success.png" width="160" alt="Success alert after buying the Yearly plan">
  <img src="docs/screenshots/subscribed.png" width="160" alt="Subscribed: the button is green">
  <img src="docs/screenshots/error.png" width="160" alt="Purchase failed alert with Try Again">
  <img src="docs/screenshots/nothing-to-restore.png" width="160" alt="Nothing to restore alert">
</p>

## Architecture

MVVM, with the store behind a protocol.

```
PremiumBricks/
  App/          PremiumBricksApp: creates the store and the view model
  Store/        Plan, PurchaseService (the protocol), MockPurchaseService (the stub)
  Paywall/      PaywallViewModel, PaywallState, PaywallView, Feature, LegalLink
    Components/ HeroHeader, FeatureRow, PlanCard, PurchaseButton, FooterLink, SafariView
  Design/       Palette, LineHeight, PressedOpacityStyle
```

- **The view model** holds the selected plan and one `PaywallState`: idle, purchasing, restoring, subscribed
  or failed. Everything the screen shows is computed from it: which controls are enabled, the button title,
  the alert. With one enum instead of separate flags, the screen cannot be loading and showing an error at
  the same time.
- **The store** is a protocol, `PurchaseService`, with `purchase(_:)` and `restorePurchases()`. The app uses
  `MockPurchaseService`. A StoreKit 2 version would conform to the same protocol (`Product.purchase()`,
  `AppStore.sync()`), and neither the view model nor the screen would change.
- **The views** draw the state and pass taps on. They hold no logic beyond layout.

Why this way:

- The task asks for a well-known architecture. MVVM is the usual one in SwiftUI, and for one screen TCA or
  VIPER would add more structure than there is code.
- The protocol makes the view model testable. The unit tests use a store that answers only when the test
  tells it to, so they can check the loading state in the middle of a request.
- `ObservableObject` rather than `@Observable`: the app supports iOS 16, and the Observation framework starts
  at iOS 17.
- No dependencies: SwiftUI and Swift Testing cover everything this screen needs.
- Swift 6 language mode with strict concurrency checking. The view model and the store run on the main actor.

## Layout and accessibility

- The mockup's frame is 390 x 844 pt, the size of an iPhone 16e. On that simulator the app's elements sit
  within 1 pt of the mockup, checked with screenshot overlays and the elements' frames.
- Text uses the system text styles, so it follows Dynamic Type. Figma's styles put text on taller lines than
  SwiftUI does (15 pt text on 20 pt lines, for example), and a small `lineHeight` modifier adds the difference.
- On small screens such as the iPhone SE, the photo, the title and the benefits scroll, while the plans and
  the button stay pinned at the bottom, so the button is always visible. At accessibility text sizes the
  whole screen scrolls instead. Text sizes are capped at AX3.
- VoiceOver reads each plan card as one element with a "selected" trait. The title is a header, and the photo
  is hidden as decoration.
- The footer links and the close button have 44 pt tap targets, Apple's minimum, and their text stays where
  the mockup puts it.

## What was unclear, and what I assumed

1. **The plan selected at launch.** The mockup has two frames, one with Monthly selected and one with Yearly.
   The app starts on Monthly, as in the first frame.
2. **The button title.** The frames show "Start Free Trial" for Monthly and "Continue" for Yearly. Only Monthly
   has a trial, so the title follows the selected plan.
3. **The close button.** A one-screen app has nothing to go back to. The button shows an alert and starts the
   paywall over, which also resets the demo.
4. **Loading, error and success have no designs.** I used a spinner inside the button, system alerts, and a
   green "Subscribed" button in the mockup's colours.
5. **"Save 30%".** 12 x $14.99 = $179.88 a year, so $129.99 saves 27.7%. The text stays as in the mockup; a
   real app would compute it from the store's prices.
6. **Prices are fixed strings.** With StoreKit they would come from `Product.displayPrice`, in the user's
   currency.
7. **Terms of Use and Privacy Policy** have no real pages, so they open placeholders on example.com.
8. **Restore.** The stub only knows about purchases made since the app launched. Restoring before buying is
   reported as "Nothing to restore", an error without a retry button, because trying again would not help.
9. **Light mode only.** The photo has a white background.
10. **Images and icons** are exported from the mockup's Figma file.
11. **Runtime warnings on iOS 26.** When an alert or the context menu opens, Xcode logs that adding
    `_UIGravityWellEffectAnchorView` or `_UIReparentingView` to `UIHostingController.view` is not supported.
    These are UIKit's own views; the app's code adds no views to the hosting controller.
12. **iOS 16.** The deployment target is 16.0, and the compiler checks every API against it. The oldest
    simulator runtime I had was iOS 17.0. The tests pass there, on iOS 26, and on an iPhone SE.

## How I used AI

I built this with Claude Code (Anthropic).

- **Delegated:** reading the Figma file through Figma's MCP server (sizes, colours, fonts, exported images);
  the first versions of the views, the view model and the tests; screenshot comparisons with the mockup;
  drafts of this README.
- **Decided and checked myself:** the scope, the architecture and the assumptions above; every state on the
  simulator; the screen next to the mockup; the commit history.
- **Where AI let me down.** Each of these was caught by checking the result:
  1. Figma's MCP server refused the original file because I only had view access. Duplicating the file to my
     drafts fixed it, after two calls of a small free allowance went on the refusal.
  2. Figma's design data placed the header photo at a scale and position that do not match Figma's own
     render. The numbers the AI then estimated from the render by eye were wrong too: the photo came out
     smaller and shifted. The position was then fitted numerically against the render.
  3. The photo had only a width and `.scaledToFit()`, so SwiftUI fitted it into the header's height and drew
     it 360 pt wide instead of 392. This showed up only on an overlay with the mockup.
  4. The scroll view's content was narrower than the screen and was placed from the left, which moved the
     header and the photo 12 pt off centre. Also found on the overlay.
  5. At the largest standard text size, the pinned part got only half of the screen and the plan
     descriptions were cut off. The first fix then broke "Yearly" in the middle of the word. Both were found
     on screenshots at that size; the plans now get their full height, and the badge moves under the title
     when the row is too narrow.
  6. The AI's own build plan, written before its context was compacted, said the whole screen scrolls on an
     iPhone SE. That contradicted what we had agreed earlier: keep the purchase button pinned. It was caught
     by re-reading the conversation before the screen was built.
