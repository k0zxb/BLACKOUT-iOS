import XCTest

/// One test per tab, so a broken screen doesn't cost the screenshots of the others.
final class ScreenshotTourTests: BlackoutUITestCase {
    func testHome() {
        launch(reset: true)
        expect("intro.continue", "exists == true AND isHittable == true")
        snap("01-intro")
        finishIntro()
        snap("02-home")
        push("home.device")
        snap("12-device")
        app.navigationBars.buttons.firstMatch.tap()
        push("home.settings")
        snap("13-settings")
    }

    func testWallpapers() {
        open("Wallpapers")
        snap("03-wallpapers")
        scrollTo("gallery.cell.wp_horizon")
        element("gallery.cell.wp_horizon").tap()
        expect("detail.close", "exists == true AND isHittable == true")
        snap("04-wallpaper-detail")
    }

    func testIcons() {
        open("Icons")
        snap("05-icons")
        push("icons.pack.graphite")
        snap("06-icon-pack")
        scrollTo("icons.install")
        element("icons.install").tap()
        XCTAssertTrue(app.buttons["Done"].firstMatch.waitForExistence(timeout: 15), "The install guide did not open")
        snap("07-install-guide")
    }

    func testWidgets() {
        open("Widgets")
        snap("08-widgets")
        push("widgets.kind.clock")
        snap("09-widget-editor")
    }

    func testThemes() {
        open("Themes")
        snap("10-themes")
        push("themes.cell.signal")
        snap("11-theme-detail")
    }

    private func open(_ tab: String) {
        launch(reset: true)
        finishIntro()
        openTab(tab)
    }

    /// Images load and entrances animate, so this keeps the first screen that stays the same for three captures.
    private func snap(_ name: String) {
        var shot = XCUIScreen.main.screenshot()
        var repeats = 0
        for _ in 0..<20 where repeats < 3 {
            let next = XCUIScreen.main.screenshot()
            repeats = next.pngRepresentation == shot.pngRepresentation ? repeats + 1 : 0
            shot = next
        }
        // Explicit PNG: the default format may be HEIC, which Windows can't open without a codec.
        let attachment = XCTAttachment(data: shot.pngRepresentation, uniformTypeIdentifier: "public.png")
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
