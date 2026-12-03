# CLAUDE.md

Rules for an AI assistant working in this repository.

- **One screen.** The app is the paywall and nothing else.
- **iOS 16 is the target.** No `@Observable` and no iOS 17+ API without `#available`. Swift 6 language mode
  with strict concurrency: the view model and the store are `@MainActor`.
- **No third-party dependencies.** If one ever becomes necessary: Swift Package Manager only, explained in the
  README.
- **No StoreKit.** `MockPurchaseService` stands in for the store. Anything new the screen needs from a store
  goes into the `PurchaseService` protocol first.
- **Every state stays reachable in the running app.** A new state goes into the README's table and into
  `PaywallStatesUITests`.
- **Before a commit:** `xcodebuild test` passes, unit and UI tests. After a layout change, compare the screen
  with the mockup on a 390 x 844 pt simulator (iPhone 16e).
- **The project file** is a plain Xcode project with synchronized folders: a file added to a folder is part of
  its target without editing the project.
- **Commits** are small and conventional (`feat:`, `fix:`, `test:`, `docs:`), and the body says why.
