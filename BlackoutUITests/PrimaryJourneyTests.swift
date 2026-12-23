import XCTest

final class PrimaryJourneyTests: BlackoutUITestCase {
    func testChoicesAreAppliedAndSurviveRelaunch() {
        launch(reset: true)
        finishIntro()

        openTab("Wallpapers")
        scrollTo("gallery.cell.wp_void")
        element("gallery.cell.wp_void").tap()
        expect("detail.favorite", "exists == true AND isSelected == false")
        tap("detail.favorite")
        expect("detail.favorite", "exists == true AND isSelected == true")
        tap("detail.use")
        // The button is disabled once its wallpaper is in use.
        expect("detail.use", "exists == true AND isEnabled == false")
        tap("detail.close")
        expect("detail.close", "exists == false")

        openTab("Themes")
        push("themes.cell.signal")
        scrollTo("themes.apply")
        XCTAssertTrue(element("themes.apply").isEnabled, "Signal is already applied after a reset")
        element("themes.apply").tap()
        expect("themes.apply", "exists == true AND isEnabled == false")

        openTab("Home")
        push("home.settings")
        scrollTo("settings.haptics")
        expect("settings.haptics", "exists == true AND value == '1'")
        // The element spans the whole row, but only the switch at its trailing end reacts to a tap.
        element("settings.haptics").coordinate(withNormalizedOffset: CGVector(dx: 0.92, dy: 0.5)).tap()
        expect("settings.haptics", "exists == true AND value == '0'")

        app.terminate()
        launch(reset: false)
        expect("home.settings", "exists == true AND isHittable == true")
        XCTAssertFalse(element("intro.continue").exists, "The intro came back after a relaunch")
        push("home.settings")
        scrollTo("settings.haptics")
        expect("settings.haptics", "exists == true AND value == '0'")

        openTab("Themes")
        push("themes.cell.signal")
        expect("themes.apply", "exists == true AND isEnabled == false")
    }
}
