import XCTest

final class SmokeUITests: XCTestCase {

    override func setUp() {
        continueAfterFailure = false
    }

    func testTabsRenderWithSeededData() {
        let app = XCUIApplication()
        app.launch()

        // First launch triggers the notification permission alert — accept it.
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let allow = springboard.alerts.buttons["Allow"]
        if allow.waitForExistence(timeout: 5) {
            allow.tap()
        }

        // Transactions tab: seeded data visible.
        XCTAssertTrue(app.navigationBars["Transactions"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["Groceries"].firstMatch.waitForExistence(timeout: 5))

        // Budgets tab renders seeded budgets.
        app.tabBars.buttons["Budgets"].tap()
        XCTAssertTrue(app.navigationBars["Budgets"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Groceries"].firstMatch.waitForExistence(timeout: 5))

        // Trends tab renders charts without crashing.
        app.tabBars.buttons["Trends"].tap()
        XCTAssertTrue(app.navigationBars["Trends"].waitForExistence(timeout: 5))

        // Settings tab shows the Face ID toggle and data tools.
        app.tabBars.buttons["Settings"].tap()
        XCTAssertTrue(app.navigationBars["Settings"].waitForExistence(timeout: 5))
        XCTAssertTrue(
            app.switches["Require Face ID"].firstMatch.exists
                || app.staticTexts["Require Face ID"].firstMatch.exists
        )
    }

    func testAddTransactionFlow() {
        let app = XCUIApplication()
        app.launch()

        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let allow = springboard.alerts.buttons["Allow"]
        if allow.waitForExistence(timeout: 3) {
            allow.tap()
        }

        XCTAssertTrue(app.navigationBars["Transactions"].waitForExistence(timeout: 10))
        app.navigationBars["Transactions"].buttons.element(boundBy: 0).tap()

        let amountField = app.textFields.firstMatch
        XCTAssertTrue(amountField.waitForExistence(timeout: 5))
        amountField.tap()
        amountField.typeText("4.50")

        app.buttons["Save"].tap()
        // Sheet dismisses back to the list.
        XCTAssertTrue(app.navigationBars["Transactions"].waitForExistence(timeout: 5))
    }
}
