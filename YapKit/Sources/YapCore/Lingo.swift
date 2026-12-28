import Foundation

public struct LingoEntry: Sendable, Identifiable {
    public let to: String
    public let from: [String]
    public let vibe: Vibe
    public var id: String { "\(to)-\(vibe.rawValue)" }
}

public enum Lingo {
    private static func e(_ to: String, _ vibe: Vibe, _ from: String...) -> LingoEntry {
        LingoEntry(to: to, from: from, vibe: vibe)
    }

    public static let all: [LingoEntry] = [
        e("no cap", .lowkey, "i'm not lying", "i am not lying", "not lying", "no lie", "i'm not joking", "i'm not kidding"),
        e("fr", .lowkey, "seriously", "genuinely"),
        e("fr fr", .lowkey, "for real"),
        e("ngl", .lowkey, "honestly", "not going to lie", "i have to admit"),
        e("tbh", .lowkey, "to be honest"),
        e("idk", .lowkey, "i don't know", "i do not know"),
        e("idc", .lowkey, "i don't care", "i do not care"),
        e("rn", .lowkey, "right now", "at the moment"),
        e("imo", .lowkey, "in my opinion"),
        e("iykyk", .lowkey, "if you know you know"),
        e("bussin", .lowkey, "delicious", "tasty", "so good", "really good", "very good"),
        e("fire", .lowkey, "good", "cool", "amazing", "awesome", "excellent", "fantastic", "wonderful", "incredible", "nice"),
        e("goated", .lowkey, "great", "the best", "legendary"),
        e("lowkey", .lowkey, "really", "very", "kind of", "sort of", "pretty much", "a little"),
        e("highkey", .lowkey, "extremely", "definitely", "absolutely", "totally", "obviously"),
        e("you ate that", .lowkey, "good job", "great job", "well done", "nice work", "good work"),
        e("ate that", .lowkey, "nailed it", "crushed it", "killed it", "did amazing", "did great"),
        e("mid", .lowkey, "bad", "boring", "average", "mediocre", "disappointing"),
        e("so mid", .lowkey, "terrible", "awful", "horrible"),
        e("cooked", .lowkey, "tired", "exhausted", "in trouble", "doomed", "screwed", "worn out", "burned out"),
        e("bet", .lowkey, "yes", "okay", "ok", "sounds good", "alright"),
        e("say less", .lowkey, "got it", "i understand", "understood", "no problem"),
        e("sus", .lowkey, "suspicious", "sketchy", "shady"),
        e("rizz", .lowkey, "charm", "charisma"),
        e("rizzing", .lowkey, "flirting"),
        e("delulu", .lowkey, "delusional", "in denial"),
        e("fit", .lowkey, "outfit"),
        e("fits", .lowkey, "outfits"),
        e("drip", .lowkey, "style"),
        e("cringe", .lowkey, "embarrassing", "awkward"),
        e("down bad", .lowkey, "obsessed", "lovesick"),
        e("salty", .lowkey, "jealous", "bitter"),
        e("glow up", .lowkey, "improvement", "transformation"),
        e("the ick", .lowkey, "turned off"),
        e("main character energy", .lowkey, "confidence"),
        e("living rent free in my head", .lowkey, "stuck in my head"),
        e("it's giving", .lowkey, "it looks like", "it feels like", "it seems like"),
        e("understood the assignment", .lowkey, "did exactly what was needed", "did it right"),
        e("touch grass", .lowkey, "go outside"),
        e("left on read", .lowkey, "ignored"),

        e("nah", .highkey, "no", "no way"),
        e("yo", .highkey, "hello", "hi", "hey"),
        e("ty", .highkey, "thank you", "thanks"),
        e("i gotchu", .highkey, "you're welcome", "i've got you"),
        e("bestie", .highkey, "friend", "buddy"),
        e("besties", .highkey, "friends"),
        e("yapping", .highkey, "talking", "chatting", "rambling"),
        e("yap", .highkey, "talk", "chat"),
        e("yapped", .highkey, "talked", "chatted"),
        e("crashing out", .highkey, "angry", "mad", "furious", "upset", "freaking out", "losing it"),
        e("boutta knock out", .highkey, "going to bed", "going to sleep"),
        e("boutta", .highkey, "going to", "gonna", "about to"),
        e("tryna", .highkey, "trying to", "want to", "wanna"),
        e("real", .highkey, "i agree", "agreed", "exactly", "that's true", "true"),
        e("a W", .highkey, "a win", "a victory", "a success"),
        e("nobody", .lowkey, "no one"),
        e("gm", .highkey, "good morning"),
        e("gn", .highkey, "good night"),
        e("lowkey fire", .lowkey, "pretty good", "pretty cool", "not bad"),
        e("i'm tryna", .highkey, "i want to", "i'm trying to"),
        e("an L", .highkey, "a loss", "a defeat", "a failure"),
        e("flopped", .highkey, "failed"),
        e("that's wild", .highkey, "that's crazy", "that's insane"),
        e("bc", .highkey, "because"),
        e("prolly", .highkey, "probably"),
        e("aight i'm out", .highkey, "goodbye", "bye", "see you later"),
        e("gotta", .highkey, "have to", "need to", "must"),
        e("kinda", .highkey, "somewhat"),
        e("dip", .highkey, "leave"),
        e("dipped", .highkey, "left early"),
        e("pull up", .highkey, "come over", "come here", "stop by"),
        e("link up", .highkey, "meet up", "hang out", "get together"),
        e("vibing", .highkey, "relaxing", "chilling"),
        e("locked in", .highkey, "focused", "concentrating"),
        e("lock in", .highkey, "focus", "concentrate"),
        e("flexing", .highkey, "bragging", "showing off"),
        e("ghosted", .highkey, "stopped replying", "stopped responding"),
        e("slaps", .highkey, "sounds great", "sounds amazing"),
        e("hits different", .highkey, "is special", "feels different"),
        e("broke", .highkey, "out of money"),
        e("munch", .highkey, "eat"),
        e("the tea", .highkey, "gossip", "the news"),
        e("receipts", .highkey, "proof", "evidence"),
        e("simp", .highkey, "admirer"),
        e("based", .highkey, "bold"),
        e("my bad", .highkey, "sorry", "i apologize", "i'm sorry"),
        e("wyd", .highkey, "what are you doing", "what are you up to"),
        e("hbu", .highkey, "how about you", "what about you"),
        e("ily", .highkey, "i love you"),
        e("omw", .highkey, "on my way", "i'm on my way"),

        e("u", .unhinged, "you"),
        e("ur", .unhinged, "your", "you're", "you are"),
        e("i'm obsessed it ate", .unhinged, "i love it", "i love this"),
        e("sending me", .unhinged, "funny", "hilarious"),
        e("chat", .unhinged, "everyone", "everybody", "guys", "you guys"),
        e("the final boss", .unhinged, "my boss", "the boss", "my manager"),
        e("din din", .unhinged, "dinner"),
        e("on the grind", .unhinged, "at work", "working"),
        e("the crib", .unhinged, "my house", "my place", "my apartment"),
        e("unhinged", .unhinged, "crazy", "insane", "wild"),
        e("giving npc", .unhinged, "weird", "strange"),
        e("deceased", .unhinged, "laughing"),
        e("the whip", .unhinged, "my car", "the car"),
        e("bands", .unhinged, "money", "cash"),
        e("in my flop era", .unhinged, "sad", "depressing"),
        e("in my healing era", .unhinged, "resting", "recovering"),
        e("popping off", .unhinged, "excited", "hyped"),
        e("snatched", .unhinged, "beautiful", "gorgeous"),
        e("aura", .unhinged, "reputation", "presence"),
        e("lost aura", .unhinged, "embarrassed myself", "embarrassed"),
        e("brain rot", .unhinged, "nonsense", "stupid stuff"),
        e("6 7", .unhinged, "so so", "so-so"),
        e("snack", .unhinged, "cutie"),
        e("side quest", .unhinged, "errand"),
        e("side quests", .unhinged, "errands"),
        e("lore", .unhinged, "history", "backstory")
    ]
}

/// Swaps plain words for slang. Built once per settings change; fast enough to run on every space.
public final class Converter: @unchecked Sendable {
    public let settings: YapSettings
    private let map: [String: String]
    private let regex: NSRegularExpression?
    private static let protected = try! NSRegularExpression(pattern: #"\S*(?:@|#|://|www\.)\S*"#)
    private static let word = try! NSRegularExpression(pattern: #"[\p{L}][\p{L}'’]*"#)

    public init(_ settings: YapSettings) {
        self.settings = settings
        var map: [String: String] = [:]
        for entry in Lingo.all where entry.vibe.rawValue <= settings.vibe.rawValue && !settings.off.contains(entry.to) {
            for from in entry.from { map[from] = entry.to }
        }
        for word in settings.custom {
            let from = word.from.lowercased().trimmingCharacters(in: .whitespaces)
            if !from.isEmpty { map[from] = word.to }
        }
        self.map = map
        let keys = map.keys.sorted { ($0.count, $0) > ($1.count, $1) }
            // "no" only becomes "nah" as an answer, never in "no milk".
            .map { NSRegularExpression.escapedPattern(for: $0) + ($0 == "no" ? #"(?=\s*(?:[,.!?]|$))"# : "") }
        regex = keys.isEmpty ? nil : try? NSRegularExpression(
            pattern: "(?<![\\p{L}\\p{N}'])(?:" + keys.joined(separator: "|") + ")(?![\\p{L}\\p{N}']|-\\p{L})",
            options: [.caseInsensitive])
    }

    public func convert(_ text: String) -> String {
        let clean = text.replacingOccurrences(of: "’", with: "'")
        let ns = clean as NSString
        var out = ""
        var at = 0
        // Links, handles and hashtags are copied through untouched.
        for match in Self.protected.matches(in: clean, range: NSRange(location: 0, length: ns.length)) {
            out += swap(ns.substring(with: NSRange(location: at, length: match.range.location - at)), start: at == 0)
            out += ns.substring(with: match.range)
            at = match.range.location + match.range.length
        }
        return out + swap(ns.substring(from: at), start: at == 0)
    }

    private func swap(_ text: String, start: Bool) -> String {
        let ns = text as NSString
        guard let regex else { return lower(text, start: start) }
        var out = ""
        var at = 0
        for match in regex.matches(in: text, range: NSRange(location: 0, length: ns.length)) {
            out += lower(ns.substring(with: NSRange(location: at, length: match.range.location - at)), start: start && at == 0)
            let found = ns.substring(with: match.range)
            var slang = map[found.lowercased()] ?? found
            // Lowkey keeps normal capitals, so a swapped first word stays capitalized.
            if settings.vibe == .lowkey, let first = found.first, first.isUppercase, found.lowercased().first != "i" || found.count == 1 {
                slang = slang.prefix(1).uppercased() + slang.dropFirst()
            }
            out += slang
            at = match.range.location + match.range.length
        }
        return out + lower(ns.substring(from: at), start: start && at == 0)
    }

    private func lower(_ text: String, start: Bool) -> String {
        guard settings.vibe != .lowkey else { return text }
        guard settings.keepNames else { return text.lowercased() }
        let ns = text as NSString
        let out = NSMutableString(string: text)
        for match in Self.word.matches(in: text, range: NSRange(location: 0, length: ns.length)).reversed() {
            let found = ns.substring(with: match.range)
            let before = ns.substring(to: match.range.location).trimmingCharacters(in: .whitespaces)
            let opensSentence = before.isEmpty ? start : ".!?\n".contains(before.last!)
            let isI = found == "I" || found.hasPrefix("I'")
            if opensSentence || isI { out.replaceCharacters(in: match.range, with: found.lowercased()) }
        }
        return out as String
    }

    /// Converts a whole message and signs it off in the current vibe.
    public func cook(_ text: String, take: Int = 0) -> String {
        var body = convert(text.trimmingCharacters(in: .whitespacesAndNewlines))
        while let last = body.last, last == "." || last.isWhitespace { body.removeLast() }
        return body.isEmpty ? "" : body + ending(for: body, mood: Mood(of: text), take: take)
    }

    public func ending(for body: String, mood: Mood, take: Int) -> String {
        let signedOff = ["no cap", "fr", "fr fr", "ngl", "tbh"].contains { body.lowercased().hasSuffix($0) }
        let question = body.hasSuffix("?")
        let hasEmoji = body.unicodeScalars.last.map { $0.properties.isEmojiPresentation || $0.value == 0xFE0F } ?? false
        if mood == .serious || hasEmoji { return "" }
        switch settings.vibe {
        case .lowkey: return ""
        case .highkey:
            if signedOff || question { return "" }
            return [" ngl", " fr", " no cap"][take % 3]
        case .unhinged:
            let emoji = settings.emoji ? " " + mood.emoji(take: take) : ""
            return question || signedOff ? emoji : " " + mood.signOff(take: take) + emoji
        }
    }
}
