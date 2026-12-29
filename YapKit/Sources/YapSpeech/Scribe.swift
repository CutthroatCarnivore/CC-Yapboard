import Foundation
import WhisperKit

public enum YapModel: String, Codable, CaseIterable, Identifiable, Sendable {
    case accurate = "openai_whisper-large-v3-v20240930_626MB"
    case quick = "openai_whisper-base"
    public var id: String { rawValue }
    public var name: String { self == .accurate ? "Most accurate" : "Quick" }
    public var detail: String {
        if Scribe.bundled(self) != nil {
            return self == .accurate ? "Whisper Large v3 Turbo · built in" : "Whisper Base · built in"
        }
        return self == .accurate ? "Whisper Large v3 Turbo, one 626 MB download" : "Whisper Base, about 150 MB, makes more mistakes"
    }
}

public struct YapSegment: Codable, Hashable, Sendable {
    public var start: Double, end: Double, text: String
    public init(start: Double, end: Double, text: String) { self.start = start; self.end = end; self.text = text }
}

public struct YapTranscript: Codable, Hashable, Sendable {
    public var text: String
    public var language: String
    public var segments: [YapSegment]
    public init(text: String, language: String, segments: [YapSegment]) {
        self.text = text; self.language = language; self.segments = segments
    }

    public var srt: String {
        segments.enumerated().map { i, s in "\(i + 1)\n\(Self.clock(s.start)) --> \(Self.clock(s.end))\n\(s.text)\n" }.joined(separator: "\n")
    }

    static func clock(_ t: Double) -> String {
        let ms = Int((max(0, t) * 1000).rounded())
        return String(format: "%02d:%02d:%02d,%03d", ms / 3_600_000, ms / 60_000 % 60, ms / 1000 % 60, ms % 1000)
    }
}

/// On-device Whisper. Audio never leaves the phone; only the model is downloaded, once.
public actor Scribe {
    private let base: URL
    private var kit: WhisperKit?
    private var loaded: YapModel?

    public init(base: URL) { self.base = base }

    public static func isInstalled(_ model: YapModel, base: URL) -> Bool {
        bundled(model) != nil || (FileManager.default.fileExists(atPath: marker(model, base).path)
            && FileManager.default.fileExists(atPath: folder(model, base).path))
    }

    public static func bundled(_ model: YapModel) -> URL? {
        #if os(macOS)
        let root = ProcessInfo.processInfo.environment["YAP_MODELS"].map { URL(fileURLWithPath: $0) }
        #else
        let root = Bundle.main.resourceURL?.appendingPathComponent("SpeechModels")
        #endif
        guard let url = root?.appendingPathComponent(model.rawValue),
              ["AudioEncoder.mlmodelc", "TextDecoder.mlmodelc", "MelSpectrogram.mlmodelc", "tokenizer.json", "tokenizer_config.json"].allSatisfy({
                  FileManager.default.fileExists(atPath: url.appendingPathComponent($0).path)
              }) else { return nil }
        return url
    }

    private static func marker(_ model: YapModel, _ base: URL) -> URL { base.appendingPathComponent("\(model.rawValue).ready") }
    private static func folder(_ model: YapModel, _ base: URL) -> URL {
        base.appendingPathComponent("models/argmaxinc/whisperkit-coreml/\(model.rawValue)")
    }

    public static func remove(_ model: YapModel, base: URL) {
        try? FileManager.default.removeItem(at: marker(model, base))
        try? FileManager.default.removeItem(at: folder(model, base))
    }

    public func prepare(_ model: YapModel, progress: @escaping @Sendable (Double) -> Void = { _ in }) async throws {
        if loaded == model, kit != nil { return }
        kit = nil
        loaded = nil
        if let local = Self.bundled(model) {
            progress(1)
            kit = try await WhisperKit(WhisperKitConfig(
                modelFolder: local.path, tokenizerFolder: local,
                verbose: false, prewarm: false, load: true, download: false))
            loaded = model
            return
        }
        try FileManager.default.createDirectory(at: base, withIntermediateDirectories: true)
        var url = base
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try? url.setResourceValues(values)

        var path = Self.folder(model, base)
        if !Self.isInstalled(model, base: base) || !FileManager.default.fileExists(atPath: path.path) {
            path = try await WhisperKit.download(variant: model.rawValue, downloadBase: base) { progress($0.fractionCompleted) }
        }
        progress(1)
        kit = try await WhisperKit(WhisperKitConfig(
            downloadBase: base, modelFolder: path.path, tokenizerFolder: base,
            verbose: false, prewarm: true, load: true, download: false))
        loaded = model
        // Written only after a full load, so a broken download is fetched again.
        try Data().write(to: Self.marker(model, base))
    }

    /// `language` is a code like "en" or "es"; nil detects it.
    public func transcribe(_ file: URL, language: String? = nil, onText: @escaping @Sendable (String) -> Void = { _ in }) async throws -> YapTranscript {
        guard let kit else { throw CocoaError(.featureUnsupported) }
        var language = language
        if language == nil { language = try? await kit.detectLanguage(audioPath: file.path).language }
        // A short, properly written example keeps capitals and punctuation in the output.
        let style = loaded == .accurate ? Self.styles[language ?? ""] : nil
        let example = style.flatMap { text in
            kit.tokenizer.map { tokenizer in tokenizer.encode(text: " " + text).filter { $0 < tokenizer.specialTokens.specialTokenBegin } }
        }
        let options = DecodingOptions(
            task: .transcribe, language: language, temperature: 0, temperatureFallbackCount: 5,
            usePrefillPrompt: true, detectLanguage: language == nil, skipSpecialTokens: true,
            withoutTimestamps: false, promptTokens: example, suppressBlank: true, chunkingStrategy: .vad)
        let results = try await kit.transcribe(audioPath: file.path, decodeOptions: options) { part in
            onText(part.text)
            return nil
        }
        let segments = results.flatMap(\.segments).sorted { $0.start < $1.start }
            .map { YapSegment(start: Double($0.start), end: Double($0.end), text: Self.tidy($0.text)) }
            // On silence Whisper can echo the example instead of hearing nothing.
            .filter { segment in !segment.text.isEmpty && style?.contains(segment.text) != true }
        return YapTranscript(text: segments.map(\.text).joined(separator: " "), language: results.first?.language ?? language ?? "en", segments: segments)
    }

    static let styles = [
        "en": "Hello, Mr. Smith. Did you get my message? I'm on my way.",
        "es": "Hola, señor García. ¿Recibió mi mensaje? Ya voy en camino."
    ]

    /// Drops leftover tokens and Whisper's "[BLANK_AUDIO]" style notes.
    static func tidy(_ text: String) -> String {
        text.replacingOccurrences(of: #"<\|[^|]*\|>"#, with: "", options: .regularExpression)
            .replacingOccurrences(of: #"\[(?:BLANK_AUDIO|SILENCE|MUSIC|NOISE)\]"#, with: "", options: [.regularExpression, .caseInsensitive])
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
