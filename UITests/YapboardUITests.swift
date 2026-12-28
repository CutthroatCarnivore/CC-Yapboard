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
            if tab == "vibe" { app.swipeUp(); sleep(1); shot("cheatsheet") }
        }
    }

    func testKeyboardConvertsWhileTyping() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-tab", "setup"]
        app.launch()
        let prefs = XCUIApplication(bundleIdentifier: "com.apple.Preferences")
        prefs.launch()
        sleep(6)
        func open(_ label: String) {
            let row = prefs.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH %@ AND NOT elementType IN {2, 9999}", label))
                .allElementsBoundByIndex.last { $0.isHittable }
            guard let row else { shot("missing-\(label)"); return XCTFail("No \(label): " + prefs.debugDescription) }
            row.tap()
            sleep(3)
        }
        open("General")
        prefs.swipeUp()
        sleep(2)
        open("Keyboard")
        open("Keyboards")
        open("Add New Keyboard")
        shot("settings-add")
        let ours = prefs.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS 'Yapboard'")).firstMatch
        for _ in 0..<8 where !(ours.exists && ours.isHittable) { prefs.swipeUp() }
        ours.tap()
        sleep(3)
        open("Yapboard")
        let access = prefs.switches.firstMatch
        if access.waitForExistence(timeout: 5) {
            access.coordinate(withNormalizedOffset: CGVector(dx: 0.92, dy: 0.5)).tap()
            let allow = prefs.alerts.buttons["Allow"]
            if allow.waitForExistence(timeout: 4) { allow.tap() }
        }
        sleep(2)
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

        // The mic key hands off to the app, which starts listening.
        prefs.terminate()
        prefs.launch()
        sleep(4)
        prefs.searchFields.firstMatch.tap()
        sleep(3)
        shot("other-app")
        XCTAssertTrue(prefs.buttons["Speak"].waitForExistence(timeout: 8), prefs.debugDescription)
        prefs.buttons["Speak"].tap()
        sleep(1)
        shot("speak-1s")
        sleep(1)
        shot("speak-2s")
        let ask = XCUIApplication(bundleIdentifier: "com.apple.springboard").alerts.buttons["Allow"]
        if ask.waitForExistence(timeout: 8) { ask.tap() }
        let listening = app.staticTexts["Listening"].waitForExistence(timeout: 8)
        shot("talk-from-keyboard")
        XCTAssertTrue(listening, "The keyboard mic did not start the app listening")

        // A transcript sent from the app drops into the text field.
        app.terminate()
        app.launchArguments = ["-tab", "talk", "-demo", "YES"]
        app.launch()
        app.buttons["To keyboard"].tap()
        app.tabBars.buttons["Setup"].tap()
        field.tap()
        XCTAssertTrue(app.buttons["Drop it"].waitForExistence(timeout: 8))
        shot("drop-ready")
        app.buttons["Drop it"].tap()
        sleep(1)
        shot("dropped")
        XCTAssertTrue((field.value as? String ?? "").hasPrefix("the tacos were bussin, no cap."), field.value as? String ?? "")
    }

    func testTranscribesInTheApp() {
        let app = XCUIApplication()
        app.launchArguments = ["-tab", "talk", "-model", "openai_whisper-base", "-sample", "/tmp/jfk.wav"]
        app.launch()
        let plain = app.buttons["What I said"]
        let done = plain.waitForExistence(timeout: 240)
        if done { plain.tap(); sleep(1) }
        shot("transcribed")
        XCTAssertTrue(done)
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS[c] 'ask not what your country can do for you'")).firstMatch.exists)
    }
}
