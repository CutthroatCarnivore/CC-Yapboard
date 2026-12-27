import Foundation

/// What the keyboard must do to the text field: delete backwards, then insert.
public struct Edit: Equatable, Sendable {
    public var delete: Int
    public var insert: String
    public init(delete: Int = 0, insert: String = "") { self.delete = delete; self.insert = insert }
}

/// Tracks what the user really typed next to what the text field shows.
public struct YapBuffer: Sendable {
    public private(set) var raw = ""
    public private(set) var shown = ""
    private var cooked = false

    public init() {}
    public var isEmpty: Bool { raw.isEmpty }
    public var canUndo: Bool { !raw.isEmpty && raw != shown }

    public mutating func reset() { self = YapBuffer() }

    /// False when the cursor moved, the message was sent, or the app changed the text.
    public func matches(context: String?) -> Bool {
        if shown.isEmpty { return true }
        guard let context, !context.isEmpty else { return false }
        // Apps may hand the keyboard only the tail of a long message.
        return context.hasSuffix(shown) || shown.hasSuffix(context)
    }

    public mutating func type(_ text: String, with converter: Converter) -> Edit {
        if cooked || raw.count > 600 { reset() }
        raw += text
        return render(converter)
    }

    public mutating func backspace(with converter: Converter) -> Edit {
        guard !raw.isEmpty, !cooked else { reset(); return Edit(delete: 1) }
        raw.removeLast()
        return render(converter)
    }

    /// Swaps the word being typed, used by autocorrect just before a space.
    public mutating func fixLastWord(to word: String, with converter: Converter) -> Edit {
        raw = String(raw.dropLast(lastWord.count)) + word
        return render(converter)
    }

    public var lastWord: String {
        String(raw.reversed().prefix { $0.isLetter || $0 == "'" || $0 == "’" }.reversed())
    }

    public mutating func replaceAll(original: String, with text: String) -> Edit {
        let edit = diff(to: text)
        raw = original
        shown = text
        cooked = true
        return edit
    }

    public mutating func adopt(_ text: String) { raw = text; shown = text; cooked = false }

    public mutating func undo() -> Edit {
        let edit = diff(to: raw)
        reset()
        return edit
    }

    private mutating func render(_ converter: Converter) -> Edit {
        let next: String
        if converter.settings.auto {
            // Finished words convert; the word still being typed stays as typed.
            let cut = raw.lastIndex(where: { $0.isWhitespace || ".,!?;:".contains($0) }).map { raw.index(after: $0) } ?? raw.startIndex
            next = converter.convert(String(raw[..<cut])) + raw[cut...]
        } else {
            next = raw
        }
        let edit = diff(to: next)
        shown = next
        return edit
    }

    private func diff(to next: String) -> Edit {
        let same = zip(shown, next).prefix { $0 == $1 }.count
        return Edit(delete: shown.count - same, insert: String(next.dropFirst(same)))
    }
}
