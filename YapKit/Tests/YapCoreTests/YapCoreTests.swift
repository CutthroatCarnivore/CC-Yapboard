import XCTest
@testable import YapCore

final class YapCoreTests: XCTestCase {
    func make(_ vibe: Vibe, _ change: (inout YapSettings) -> Void = { _ in }) -> Converter {
        var s = YapSettings(); s.vibe = vibe; change(&s)
        return Converter(s)
    }

    func testPhrases() {
        XCTAssertEqual(make(.highkey).convert("The tacos were really good, I'm not lying"), "the tacos were bussin, no cap")
        XCTAssertEqual(make(.lowkey).convert("I'm really tired, going to bed"), "I'm lowkey cooked, going to bed")
        XCTAssertEqual(make(.highkey).convert("I’m really tired, going to bed"), "i'm lowkey cooked, boutta knock out")
        XCTAssertEqual(make(.lowkey).convert("Good job!"), "You ate that!")
        XCTAssertEqual(make(.highkey).convert("that was a win"), "that was a W")
        XCTAssertEqual(make(.highkey).convert("No, there is no milk"), "nah, there is no milk")
        XCTAssertEqual(make(.highkey).convert("Are you sure this will work"), "are you sure this will work")
    }

    func testDoesNotTouchInsideWordsLinksOrNames() {
        let c = make(.highkey)
        XCTAssertEqual(c.convert("goodness, nowhere"), "goodness, nowhere")
        XCTAssertEqual(c.convert("See https://good.com/Bad @VeryCool #Good"), "see https://good.com/Bad @VeryCool #Good")
        XCTAssertEqual(c.convert("I saw Jordan in Santa Rosa"), "i saw Jordan in Santa Rosa")
        XCTAssertEqual(make(.highkey) { $0.keepNames = false }.convert("I saw Jordan"), "i saw jordan")
    }

    func testCustomAndOff() {
        let c = make(.highkey) { $0.custom = [.init(from: "Hungry", to: "starving fr")]; $0.off = ["bussin"] }
        XCTAssertEqual(c.convert("I'm hungry, that was delicious"), "i'm starving fr, that was delicious")
    }

    func testCook() {
        XCTAssertEqual(make(.highkey).cook("The tacos were delicious.", take: 2), "the tacos were bussin no cap")
        XCTAssertEqual(make(.highkey).cook("It was fun, I'm not lying."), "it was fun, no cap")
        XCTAssertFalse(make(.unhinged) { $0.emoji = false }.cook("Dinner was delicious").unicodeScalars.contains { $0.value > 0x1F000 })
        XCTAssertEqual(make(.highkey).cook("   "), "")
    }

    func testEmojiMatchesTheMood() {
        let c = make(.unhinged)
        for (text, emoji) in [("They're out of Ghost grape", "💔"), ("He's talking again", Mood.tiredFace), ("I got no sleep", Mood.tiredFace),
                              ("Bro really said that", "💀"), ("I'm so hungry", "😭")] {
            for take in 0..<4 { XCTAssertTrue(c.cook(text, take: take).hasSuffix(emoji), c.cook(text, take: take)) }
        }
        XCTAssertTrue(c.cook("That was hilarious", take: 0).hasSuffix("💀"))
        XCTAssertTrue(c.cook("That was hilarious", take: 1).hasSuffix("😭"))
        XCTAssertEqual(c.cook("lol 😭"), "lol 😭")
        XCTAssertFalse(make(.highkey).cook("They sold out").contains("💔"))
    }

    func testNoJokesOnSeriousMessages() {
        for vibe in Vibe.allCases {
            XCTAssertEqual(make(vibe).cook("My grandpa passed away").lowercased(), "my grandpa passed away")
        }
        var s = YapSettings(); s.vibe = .unhinged
        XCTAssertTrue(SmartCook.instructions(s, for: "She died last night", take: 0).contains("no jokes"))
        XCTAssertTrue(SmartCook.instructions(s, for: "They ran out", take: 0).contains("💔"))
    }

    /// Replays the edits against a fake text field, the way the keyboard does.
    private func play(_ text: String, _ c: Converter, buffer: inout YapBuffer, field: inout String) {
        for ch in text { apply(buffer.type(String(ch), with: c), &field) }
    }
    private func apply(_ e: Edit, _ field: inout String) { field.removeLast(e.delete); field += e.insert }

    func testLiveTyping() {
        let c = make(.highkey)
        var b = YapBuffer(), field = ""
        play("That was really good", c, buffer: &b, field: &field)
        XCTAssertEqual(field, "that was lowkey good")
        play(" ", c, buffer: &b, field: &field)
        XCTAssertEqual(field, "that was bussin ")
        XCTAssertEqual(b.raw, "That was really good ")
        apply(b.backspace(with: c), &field)
        XCTAssertEqual(field, "that was lowkey good")
        play(" ", c, buffer: &b, field: &field)
        apply(b.undo(), &field)
        XCTAssertEqual(field, "That was really good ")
        XCTAssertTrue(b.isEmpty)
    }

    func testCookedTextIsLeftAloneAfterwards() {
        let c = make(.unhinged)
        var b = YapBuffer(), field = ""
        play("I love it", c, buffer: &b, field: &field)
        apply(b.replaceAll(original: b.raw, with: "obsessed fr 💀"), &field)
        XCTAssertEqual(field, "obsessed fr 💀")
        play(" ok ", c, buffer: &b, field: &field)
        XCTAssertEqual(field, "obsessed fr 💀 bet ")
        XCTAssertTrue(b.matches(context: field))
        XCTAssertFalse(b.matches(context: ""))
        XCTAssertFalse(b.matches(context: "something else"))
    }

    func testAutocorrectSwap() {
        let c = make(.highkey)
        var b = YapBuffer(), field = ""
        play("this is delicous", c, buffer: &b, field: &field)
        XCTAssertEqual(b.lastWord, "delicous")
        apply(b.fixLastWord(to: "delicious", with: c), &field)
        play(" ", c, buffer: &b, field: &field)
        XCTAssertEqual(field, "this is bussin ")
    }

    func testManualMode() {
        let c = make(.highkey) { $0.auto = false }
        var b = YapBuffer(), field = ""
        play("Really good. ", c, buffer: &b, field: &field)
        XCTAssertEqual(field, "Really good. ")
    }

    func testSmartCookGuards() {
        let s = YapSettings()
        XCTAssertEqual(SmartCook.clean("\"pull up at 7\"", original: "Come over at 7", settings: s), "pull up at 7")
        XCTAssertNil(SmartCook.clean("pull up later", original: "Come over at 7", settings: s))
        XCTAssertNil(SmartCook.clean(String(repeating: "yap ", count: 80), original: "Hi", settings: s))
    }

    func testProfileGroups() {
        let xml = "junk<?xml version=\"1.0\"?><plist version=\"1.0\"><dict><key>Entitlements</key><dict><key>com.apple.security.application-groups</key><array><string>group.b</string><string>group.a</string></array></dict></dict></plist>junk"
        XCTAssertEqual(SharedStore.profileGroups(Data(xml.utf8)), ["group.a", "group.b"])
    }

    func testTypingIsFast() {
        let c = make(.unhinged)
        let long = String(repeating: "I was talking to my friend and it was really good. ", count: 12)
        let start = Date()
        for _ in 0..<50 { _ = c.convert(long) }
        XCTAssertLessThan(Date().timeIntervalSince(start) / 50, 0.05)
    }
}
