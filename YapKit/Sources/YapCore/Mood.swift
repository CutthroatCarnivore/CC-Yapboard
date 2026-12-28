import Foundation

/// What a message is really saying, so the emoji matches it instead of being random.
public enum Mood: CaseIterable, Sendable {
    /// Real loss or illness. Never gets a joke or an emoji.
    case serious
    /// "Damn, bro": a letdown, usually a small one.
    case letdown
    /// "I'm so done": burned out, or not this again.
    case done
    /// Secondhand embarrassment.
    case cringe
    /// "I'm crying" or "I'm dead": something is hilarious.
    case funny
    /// Being extra about nothing much.
    case drama
    case plain

    private var cues: [String] {
        switch self {
        case .serious: return ["passed away", "funeral", "cancer", "in the hospital", "she died", "he died", "they died", "dad died", "mom died", "miscarriage", "suicide", "overdose", "diagnosed"]
        case .letdown: return ["sold out", "ran out", "they're out of", "they are out of", "they out of", "out of stock", "canceled", "cancelled", "heartbroken", "sad", "unfortunately", "missed it", "missed the", "broke my", "it broke", "dumped", "annoying", "pisses me off", "pissed me off", "disappointed", "disappointing", "we lost", "i lost my"]
        case .done: return ["tired", "exhausted", "burned out", "burnt out", "worn out", "no sleep", "didn't sleep", "can't sleep", "not again", "this again", "so done", "over it", "fed up", "sick of", "long day", "won't stop", "keeps talking", "talking again", "yapping again"]
        case .cringe: return ["embarrassing", "embarrassed", "awkward", "cringe", "really said", "can't believe he said", "can't believe she said"]
        case .funny: return ["funny", "hilarious", "lol", "lmao", "lmfao", "haha", "hahaha", "laughing", "cracking up", "i'm crying", "i'm dead", "i'm weak"]
        case .drama: return ["so hungry", "starving", "so bored", "so cold", "so hot", "i need", "please", "omg", "oh my god"]
        case .plain: return []
        }
    }

    private static let patterns: [(Mood, NSRegularExpression)] = allCases.compactMap { mood in
        guard !mood.cues.isEmpty else { return nil }
        let words = mood.cues.map { NSRegularExpression.escapedPattern(for: $0) }.joined(separator: "|")
        return (mood, try! NSRegularExpression(pattern: "(?<![\\p{L}'])(?:\(words))(?![\\p{L}'])", options: .caseInsensitive))
    }

    /// Reads what the user really typed, before any slang goes in.
    public init(of text: String) {
        let clean = text.replacingOccurrences(of: "’", with: "'")
        let range = NSRange(location: 0, length: (clean as NSString).length)
        self = Self.patterns.first { $0.1.firstMatch(in: clean, range: range) != nil }?.0 ?? .plain
    }

    /// 🫩 only draws on iOS 18.4 and later; older phones would show an empty box.
    public static let tiredFace: String = {
        if #available(iOS 18.4, macOS 15.4, *) { return "🫩" }
        return "😮‍💨"
    }()

    public func emoji(take: Int) -> String {
        switch self {
        case .serious: return ""
        case .letdown: return "💔"
        case .done: return Self.tiredFace
        case .cringe: return "💀"
        case .drama: return "😭"
        case .funny, .plain: return take % 2 == 0 ? "💀" : "😭"
        }
    }

    func signOff(take: Int) -> String {
        switch self {
        case .serious: return ""
        case .letdown: return "damn bro"
        case .done: return "i'm so done"
        case .cringe: return "i'm deceased"
        case .funny: return take % 2 == 0 ? "i'm dead" : "i'm weak"
        case .drama: return "fr fr"
        case .plain: return ["no cap fr fr", "it's giving main character", "chat are we cooked"][take % 3]
        }
    }
}
