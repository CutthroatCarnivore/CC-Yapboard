import XCTest

final class YapboardUITests: XCTestCase {
    private func shot(_ name: String) {
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        a.name = name
        a.lifetime = .keepAlways
        add(a)
    }

    func testScreens() {
        for (tab, demo) in [("talk", "NO"), ("talk", "YES"), ("vibe", "NO"), ("lingo", "NO"), ("setup", "NO")] {
            let app = XCUIApplication()
            app.launchArguments = ["-tab", tab, "-demo", demo]
            app.launch()
            XCTAssertTrue(app.staticTexts.firstMatch.waitForExistence(timeout: 20))
            sleep(1)
            shot("\(tab)-\(demo)")
        }
    }

    func testKeyboardConvertsWhileTyping() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-tab", "setup"]
        app.launch()
        app.buttons["Open Settings"].tap()
        let prefs = XCUIApplication(bundleIdentifier: "com.apple.Preferences")
        XCTAssertTrue(prefs.wait(for: .runningForeground, timeout: 20))
        sleep(8)
        shot("settings-app")
        let row = prefs.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH 'Keyboards'")).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 10), prefs.debugDescription)
        for _ in 0..<5 {
            if row.exists && row.isHittable { row.tap(); break }
            sleep(3)
        }
        sleep(2)
        shot("settings-keyboards")
        for name in ["Yapboard", "Allow Full Access"] {
            let toggle = prefs.switches.matching(NSPredicate(format: "label CONTAINS %@", name)).firstMatch
            XCTAssertTrue(toggle.waitForExistence(timeout: 10), prefs.debugDescription)
            if toggle.value as? String != "1" { toggle.coordinate(withNormalizedOffset: CGVector(dx: 0.92, dy: 0.5)).tap() }
            let allow = prefs.alerts.buttons["Allow"]
            if allow.waitForExistence(timeout: 3) { allow.tap() }
            sleep(1)
        }
        shot("settings-on")
        app.activate()
        let field = app.descendants(matching: .any)["tryit"].firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 20))
        field.tap()
        sleep(3)
        for _ in 0..<4 where !app.buttons["Let it cook"].exists {
            let next = app.buttons.matching(NSPredicate(format: "label IN {'Next keyboard', 'Next Keyboard', 'Emoji'}")).firstMatch
            guard next.exists else { break }
            next.tap(); sleep(3)
        }
        shot("keyboard-active")
        guard app.buttons["Let it cook"].waitForExistence(timeout: 5) else {
            return XCTFail("Yapboard is not on screen: " + app.debugDescription)
        }
        func press(_ text: String) {
            for ch in text {
                let id = ch == " " ? "space" : String(ch)
                let key = app.keys[id].firstMatch
                (key.exists ? key : app.buttons[id].firstMatch).tap()
            }
        }
        press("that was really good ")
        shot("keyboard-typed")
        XCTAssertEqual(field.value as? String, "that was bussin ")
        app.buttons["Undo"].tap()
        XCTAssertEqual(field.value as? String, "that was really good ")
        app.buttons["Let it cook"].tap()
        sleep(8)
        shot("keyboard-cooked")
        XCTAssertTrue((field.value as? String ?? "").contains("bussin"), field.value as? String ?? "")
    }
}
