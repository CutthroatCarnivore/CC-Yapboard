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
        let field = app.descendants(matching: .any)["tryit"].firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 20))
        field.tap()
        sleep(3)
        shot("keyboard-open")
        for _ in 0..<3 where !app.buttons["Let it cook"].exists {
            let next = app.buttons["Next keyboard"]
            guard next.exists else { break }
            next.tap(); sleep(2)
        }
        shot("keyboard-active")
        guard app.buttons["Let it cook"].waitForExistence(timeout: 5) else {
            print(app.debugDescription)
            return XCTFail("Yapboard is not on screen")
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
