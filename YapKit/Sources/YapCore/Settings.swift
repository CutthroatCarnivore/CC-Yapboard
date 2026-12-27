import Foundation

public enum Vibe: Int, Codable, CaseIterable, Sendable {
    case lowkey = 1, highkey, unhinged
    public var name: String {
        switch self {
        case .lowkey: return "Lowkey"
        case .highkey: return "Highkey"
        case .unhinged: return "Unhinged"
        }
    }
}

public struct CustomWord: Codable, Hashable, Identifiable, Sendable {
    public var from: String
    public var to: String
    public var id: String { from.lowercased() }
    public init(from: String, to: String) { self.from = from; self.to = to }
}

public struct YapSettings: Codable, Equatable, Sendable {
    public var vibe: Vibe = .highkey
    public var auto = true
    public var emoji = true
    public var keepNames = true
    public var autocorrect = true
    /// Slang outputs the user switched off.
    public var off: Set<String> = []
    public var custom: [CustomWord] = []
    public init() {}
}

/// Text the app transcribed and the keyboard has not inserted yet.
public struct Handoff: Codable, Equatable, Sendable {
    public var text: String
    public var date: Date
    public init(text: String, date: Date = Date()) { self.text = text; self.date = date }
    public func isFresh(now: Date = Date()) -> Bool { now.timeIntervalSince(date) < 15 * 60 }
}
