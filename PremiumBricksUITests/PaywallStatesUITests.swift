import XCTest

/// Walks the running app through the states the README lists, all but the two Safari pages, and keeps
/// screenshots of the main ones.
final class PaywallStatesUITests: XCTestCase {
    @MainActor
    func testEveryStateIsReachableInTheRunningApp() {
        continueAfterFailure = false
        let app = XCUIApplication()
        // The stub store waits 3 s instead of 1.5 s, so the loading state stays up long enough to check.
        app.launchArguments = ["-mockStoreDelay", "3"]
        app.launch()

        let purchase = app.buttons["purchaseButton"]
        XCTAssertTrue(purchase.waitForExistence(timeout: 10))
        XCTAssertEqual(purchase.label, "Start Free Trial")
        keepScreenshot("1-monthly")

        app.buttons["plan.yearly"].tap()
        XCTAssertEqual(purchase.label, "Continue")
        keepScreenshot("2-yearly")

        // An error without a retry: nothing was bought yet.
        app.buttons["restoreButton"].tap()
        let nothingToRestore = app.alerts["Nothing to restore"]
        XCTAssertTrue(nothingToRestore.waitForExistence(timeout: 10))
        keepScreenshot("3-nothing-to-restore", afterAnimations: true)
        nothingToRestore.buttons["OK"].tap()

        // Loading: the request runs and the rest of the screen is disabled.
        purchase.tap()
        XCTAssertFalse(app.buttons["plan.monthly"].isEnabled)
        keepScreenshot("4-loading")

        let welcome = app.alerts["Welcome to Premium Bricks"]
        XCTAssertTrue(welcome.waitForExistence(timeout: 10))
        keepScreenshot("5-success", afterAnimations: true)
        welcome.buttons["OK"].tap()
        XCTAssertEqual(purchase.label, "Subscribed")
        XCTAssertFalse(app.buttons["restoreButton"].isEnabled)
        keepScreenshot("6-subscribed")

        // The close button's stub shows the paywall again, from the start.
        closeAndReopen(app)
        XCTAssertEqual(purchase.label, "Start Free Trial")

        // A cancelled purchase returns quietly.
        chooseNextPurchase("Next purchase is cancelled", in: app)
        purchase.tap()
        XCTAssertFalse(app.buttons["plan.yearly"].isEnabled)
        waitUntilEnabled(app.buttons["plan.yearly"])
        XCTAssertEqual(app.alerts.count, 0)

        // An error with a retry, then the free trial.
        chooseNextPurchase("Next purchase fails", in: app)
        purchase.tap()
        let failed = app.alerts["Purchase failed"]
        XCTAssertTrue(failed.waitForExistence(timeout: 10))
        keepScreenshot("7-error", afterAnimations: true)
        failed.buttons["Try Again"].tap()
        let trial = app.alerts["Your free trial has started"]
        XCTAssertTrue(trial.waitForExistence(timeout: 10))
        trial.buttons["OK"].tap()

        // Restore finds what was bought in this launch.
        closeAndReopen(app)
        app.buttons["restoreButton"].tap()
        let restored = app.alerts["Purchases restored"]
        XCTAssertTrue(restored.waitForExistence(timeout: 10))
        restored.buttons["OK"].tap()
        XCTAssertEqual(purchase.label, "Subscribed")
    }

    @MainActor
    private func closeAndReopen(_ app: XCUIApplication) {
        app.buttons["closeButton"].tap()
        let closed = app.alerts["Paywall closed"]
        XCTAssertTrue(closed.waitForExistence(timeout: 10))
        closed.buttons["OK"].tap()
    }

    /// The debug menu: a long press on the purchase button.
    @MainActor
    private func chooseNextPurchase(_ item: String, in app: XCUIApplication) {
        app.buttons["purchaseButton"].press(forDuration: 1.2)
        let menuItem = app.buttons[item]
        XCTAssertTrue(menuItem.waitForExistence(timeout: 5))
        menuItem.tap()
    }

    @MainActor
    private func waitUntilEnabled(_ element: XCUIElement) {
        let enabled = XCTNSPredicateExpectation(predicate: NSPredicate(format: "isEnabled == true"), object: element)
        XCTAssertEqual(XCTWaiter.wait(for: [enabled], timeout: 10), .completed)
    }

    /// An alert exists before its appearing animation ends; `afterAnimations` waits for it, so the
    /// screenshot shows the alert as the user reads it.
    @MainActor
    private func keepScreenshot(_ name: String, afterAnimations: Bool = false) {
        if afterAnimations {
            Thread.sleep(forTimeInterval: 1)
        }
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
