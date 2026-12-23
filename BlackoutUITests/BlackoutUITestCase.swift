import XCTest

/// Shared steps. Elements are found by the accessibility identifiers set in the app's views.
@MainActor
class BlackoutUITestCase: XCTestCase {
    var app: XCUIApplication { XCUIApplication() }

    override func setUp() async throws {
        continueAfterFailure = false
    }

    override func tearDown() async throws {
        guard let testRun, testRun.totalFailureCount > 0 else { return }
        let tree = XCTAttachment(string: app.debugDescription)
        tree.name = "failure-elements"
        tree.lifetime = .keepAlways
        add(tree)
    }

    func launch(reset: Bool) {
        let app = XCUIApplication()
        app.launchArguments = reset ? ["-resetState"] : []
        app.launch()
    }

    /// SwiftUI may surface an identifier as a button, a switch or another element, so this accepts any type.
    func element(_ id: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: id).firstMatch
    }

    /// Waits until the element satisfies `condition`, an NSPredicate format such as "exists == true".
    func expect(_ id: String, _ condition: String, timeout: TimeInterval = 15,
                file: StaticString = #filePath, line: UInt = #line) {
        let expectation = XCTNSPredicateExpectation(predicate: NSPredicate(format: condition), object: element(id))
        let result = XCTWaiter().wait(for: [expectation], timeout: timeout)
        XCTAssertEqual(result, .completed, "\(id) did not reach: \(condition)", file: file, line: line)
    }

    func tap(_ id: String, file: StaticString = #filePath, line: UInt = #line) {
        expect(id, "exists == true AND isHittable == true", file: file, line: line)
        element(id).tap()
    }

    /// Scrolls the current screen until the element can be tapped.
    func scrollTo(_ id: String, file: StaticString = #filePath, line: UInt = #line) {
        let target = element(id)
        // Lazy grids create cells only near the visible area, so a missing element is not yet a failure.
        _ = target.waitForExistence(timeout: 3)
        for _ in 0..<16 {
            if target.exists, target.isHittable { return }
            let isAbove = target.exists && target.frame.midY < app.frame.midY
            // Drags along the side margin to stay off controls, and holds at the end so the content doesn't fling past.
            let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.025, dy: isAbove ? 0.4 : 0.7))
            let end = app.coordinate(withNormalizedOffset: CGVector(dx: 0.025, dy: isAbove ? 0.7 : 0.4))
            start.press(forDuration: 0.05, thenDragTo: end, withVelocity: .default, thenHoldForDuration: 0.1)
        }
        expect(id, "exists == true AND isHittable == true", timeout: 2, file: file, line: line)
    }

    /// Follows a navigation link and checks that its screen was left.
    func push(_ id: String, file: StaticString = #filePath, line: UInt = #line) {
        scrollTo(id, file: file, line: line)
        element(id).tap()
        expect(id, "exists == false", file: file, line: line)
    }

    func openTab(_ title: String, file: StaticString = #filePath, line: UInt = #line) {
        let tab = app.tabBars.buttons[title].firstMatch
        XCTAssertTrue(tab.waitForExistence(timeout: 15), "No tab named \(title)", file: file, line: line)
        tab.tap()
    }

    func finishIntro(file: StaticString = #filePath, line: UInt = #line) {
        tap("intro.continue", file: file, line: line)
        expect("intro.continue", "exists == false", file: file, line: line)
        expect("home.settings", "exists == true AND isHittable == true", file: file, line: line)
    }
}
