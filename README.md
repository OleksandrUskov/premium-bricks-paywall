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
   app through the purchase, restore and close states.

From the command line (use any simulator you have):

```sh
xcodebuild test -project PremiumBricks.xcodeproj -scheme PremiumBricks \
  -destination 'platform=iOS Simulator,name=iPhone 16e'
```

Tested on iPhone 17 Pro, iPhone 16e and iPhone SE with iOS 26.0, and on iPhone SE with iOS 17.0. I had no
iOS 16 runtime, so the 16.0 target rests on the compiler's availability checks. On iOS 26, Xcode logs UIKit
warnings about `UIHostingController.view` when an alert or the context menu opens; they come from UIKit's own
views.

## Every state, and how to reach it

Top to bottom, this is one walk through a single launch.

| State | How to see it |
|---|---|
| **Error without a retry** | On a fresh launch, tap **Restore Purchases**: "Nothing to restore", because nothing was bought yet. |
| **Loading** | Tap **Start Free Trial**, or **Continue** on Yearly. The stub store takes 1.5 s and the button shows a spinner. |
| **Disabled** | Meanwhile the plans, the links and the close button are disabled. |
| **Success** | "Your free trial has started" for Monthly, "Welcome to Premium Bricks" for Yearly. After OK the button is green (**Subscribed**), and the plans and Restore stay disabled. |
| **Close** | Tap the X. A real app would leave the paywall; here an alert says so, and the paywall starts over. The stub store keeps what was bought. |
| **Cancelled** | Long-press the purchase button, choose **Next purchase is cancelled** (a menu in Debug builds), then tap the button. The screen goes back to idle without an alert, as when a user closes the App Store sheet. |
| **Error with a retry** | Long-press, choose **Next purchase fails**, tap the button. The alert offers **Try Again**, which completes the purchase. |
| **Restored** | Tap the X, then **Restore Purchases**: "Purchases restored". |
| **Terms of Use, Privacy Policy** | At any time: they open in a Safari sheet inside the app. |

`PaywallStatesUITests` makes the same walk, all but the two Safari pages, and keeps screenshots of the main
states in the test report.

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
  or failed. Which controls are enabled and which error is shown come from it; alerts that are not errors (a
  purchase that worked, the close button's stub) sit in a separate `notice`. With one enum instead of
  separate flags, the screen cannot be loading and showing an error at the same time.
- **The store** is a protocol, `PurchaseService`, with `purchase(_:)` and `restorePurchases()`. The app uses
  `MockPurchaseService`. A StoreKit 2 version would implement the same two calls with `Product.purchase()`
  and `AppStore.sync()`. It would also load the products, so the prices come from `displayPrice`, and handle
  the `.pending` result of Ask to Buy.
- **The views** draw the state and pass taps on to the view model. The one exception is the Debug-only menu,
  which sets the stub store's next outcome directly.

Why this way:

- The task asks for a well-known architecture. MVVM is the usual one in SwiftUI, and for one screen TCA or
  VIPER would add more structure than there is code.
- The protocol makes the view model testable. The unit tests use a store that answers only when the test
  tells it to, so they can check the loading state in the middle of a request.
- `ObservableObject` rather than `@Observable`: the app supports iOS 16, and the Observation framework starts
  at iOS 17.
- No third-party dependencies: Apple's frameworks cover everything this screen needs.
- Swift 6 language mode with strict concurrency checking. The view model and the store run on the main actor.

## Layout and accessibility

- The mockup's frame is 390 x 844 pt, the size of an iPhone 16e. On that simulator the screen matches Figma's
  render of the frame, checked with screenshot overlays.
- Text uses the system text styles, so it follows Dynamic Type. Figma's styles put text on taller lines than
  SwiftUI does (15 pt text on 20 pt lines, for example), and a small `lineHeight` modifier adds the difference.
- On small screens such as the iPhone SE, the photo, the title and the benefits scroll, while the plans and
  the button stay pinned at the bottom, so the button is always visible. At accessibility text sizes the
  whole screen scrolls instead, the price moves under each plan's description and the links stack. Text
  sizes are capped at AX3.
- VoiceOver reads each plan card as one element with a "selected" trait. The title is a header; the photo and
  the benefit icons are hidden as decoration.
- The footer links and the close button have 44 pt tap targets, Apple's minimum, and their text stays where
  the mockup puts it.

## What was clear, what was not, and what I assumed

**Clear:** the layout, the copy, the colours and the fonts (read from the Figma file), and that Paywall 1 and
Paywall 2 are one screen with a different plan selected.

**Unclear, and what I assumed:**

1. **The plan selected at launch.** The mockup has two frames, one with Monthly selected and one with Yearly.
   The app starts on Monthly, as in the first frame.
2. **The button title.** The frames show "Start Free Trial" for Monthly and "Continue" for Yearly. Only Monthly
   has a trial, so the title follows the selected plan.
3. **The close button.** A one-screen app has nothing to go back to. The button shows an alert and starts the
   paywall over; the stub store keeps what was bought, which is how Restored is reached.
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

## How I used AI

I built this with Claude Code (Anthropic).

- **Delegated:** reading the Figma file through Figma's MCP server (sizes, colours, fonts, exported images);
  the first versions of the views, the view model and the tests; screenshot comparisons with the mockup;
  drafts of this README.
- **Decided and checked myself:** the scope, the architecture and the assumptions above; every state, by hand,
  on the simulator; the screen next to the mockup, at large text sizes too; the commit history. I committed
  the first version in one go at the end, one commit per layer; the commits after it are the fixes from
  checking the app by hand.
- **Where AI let me down:**
  1. **Layout numbers.** Figma's design data placed the header photo at a scale and position that do not match
     Figma's own render, and the numbers the AI then estimated from the render were wrong too. Two layout bugs
     followed: given only a width and `.scaledToFit()`, the photo was fitted into the header's height and drawn
     360 pt wide instead of 392, and the scroll view's content was laid out from the left, 12 pt off centre.
     None of it showed in the code; it showed on an overlay of the app with Figma's render, and the photo's
     position was then fitted numerically against the render.
  2. **The largest standard text size.** The plan descriptions were cut off, and the first fix broke "Yearly"
     in the middle of the word. Both were found on screenshots at that size.
  3. **Accessibility text sizes.** The plan cards ran off the screen: "$129.9" on one line and "9" on the next.
     The AI's checks at those sizes had looked only at the top of the screen. I found it by walking the app by
     hand at the largest size; now the price moves under the description there.
