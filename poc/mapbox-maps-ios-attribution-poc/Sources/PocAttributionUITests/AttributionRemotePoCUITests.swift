import XCTest

final class AttributionRemotePoCUITests: XCTestCase {
    private let helperBundleId = "com.example.PocMapboxHelper"
    private let expectedURL = "pocmapbox://opened?proof=mapbox-ios"

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func testRemoteAttributionOpensHelperApp() throws {
        let helperApp = XCUIApplication(bundleIdentifier: helperBundleId)
        helperApp.launch()
        attachScreenshot(named: "01-helper-installed")
        helperApp.terminate()

        let app = XCUIApplication()
        app.launchEnvironment["POC_AUTORUN"] = "1"
        app.launchEnvironment["POC_TILEJSON_URL"] = ProcessInfo.processInfo.environment["POC_TILEJSON_URL"] ?? "http://127.0.0.1:8000/osm-malicious.tilejson"
        app.launch()

        let statusLabel = app.staticTexts["status-label"]
        XCTAssertTrue(statusLabel.waitForExistence(timeout: 30), "PoC app did not render the status label.")

        let networkPreview = app.textViews["network-preview"]
        XCTAssertTrue(networkPreview.waitForExistence(timeout: 30), "PoC app did not render the network preview.")

        let aboutThisMapButton = app.buttons["About this map"]
        XCTAssertTrue(aboutThisMapButton.waitForExistence(timeout: 30), "Attribution button did not appear.")

        XCTAssertTrue(waitForNetworkPreview(networkPreview, toContain: expectedURL, timeout: 30), "The remote TileJSON response did not surface the malicious attribution in the UI.")
        attachScreenshot(named: "02-malicious-tilejson-loaded")

        aboutThisMapButton.tap()

        let attributionAction = app.buttons["OpenStreetMap"]
        XCTAssertTrue(attributionAction.waitForExistence(timeout: 15), "Attribution action sheet did not expose the malicious OpenStreetMap item.")
        attachScreenshot(named: "03-attribution-sheet")

        attributionAction.tap()

        XCTAssertTrue(helperApp.wait(for: .runningForeground, timeout: 20), "Helper app did not open after tapping the malicious attribution item.")

        let helperDetail = helperApp.textViews["helper-detail"]
        XCTAssertTrue(helperDetail.waitForExistence(timeout: 20), "Helper app did not render its detail view.")
        XCTAssertTrue((helperDetail.value as? String)?.contains(expectedURL) == true, "Helper app opened, but the expected custom scheme URL was not captured.")
        attachScreenshot(named: "04-helper-opened")
    }

    private func waitForNetworkPreview(_ element: XCUIElement, toContain expected: String, timeout: TimeInterval) -> Bool {
        let deadline = Date().addingTimeInterval(timeout)
        while Date() < deadline {
            if let value = element.value as? String, value.contains(expected) {
                return true
            }
            RunLoop.current.run(until: Date().addingTimeInterval(0.5))
        }
        return false
    }

    private func attachScreenshot(named name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
