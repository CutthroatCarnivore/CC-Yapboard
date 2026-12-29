import AVFoundation
import SwiftUI
import YapCore
import YapSpeech

enum Tab: String { case talk, vibe, lingo, setup }

@MainActor
final class AppModel: ObservableObject {
    enum Phase: Equatable {
        case idle, recording, loading(Double), transcribing(String), done
        var busy: Bool { switch self { case .loading, .transcribing: return true; default: return false } }
    }

    @Published var tab: Tab = .talk
    @Published var settings: YapSettings { didSet { if settings != oldValue { SharedStore.settings = settings } } }
    @Published var phase: Phase = .idle
    @Published var level: Double = 0
    @Published var seconds = 0
    @Published var transcript: YapTranscript?
    @Published var genZ = ""
    @Published var problem: String?
    @Published var fromKeyboard = false
    @Published var installed: Set<YapModel> = []
    @AppStorage("model") var model: YapModel = .accurate
    @AppStorage("language") var language = ""

    static let modelFolder = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("Speech")
    private let scribe = Scribe(base: AppModel.modelFolder)
    private var recorder: AVAudioRecorder?
    private var meter: Timer?
    private var take = 0

    init() {
        settings = SharedStore.settings
        refreshInstalled()
        #if DEBUG
        let defaults = UserDefaults.standard
        if let name = defaults.string(forKey: "tab"), let start = Tab(rawValue: name) { tab = start }
        if defaults.bool(forKey: "demo") {
            transcript = YapTranscript(text: "The tacos were really good, I'm not lying. You have to come with us next time.", language: "en", segments: [])
            genZ = Converter(settings).cook(transcript!.text)
            phase = .done
        }
        if let path = defaults.string(forKey: "sample") { transcribe(URL(fileURLWithPath: path)) }
        #endif
    }

    func reload() { settings = SharedStore.settings }
    func refreshInstalled() { installed = Set(YapModel.allCases.filter { Scribe.isInstalled($0, base: Self.modelFolder) }) }

    // MARK: Recording

    func talkFromKeyboard() {
        tab = .talk
        fromKeyboard = true
        if phase == .recording || phase.busy { return }
        startRecording()
    }

    func startRecording() {
        problem = nil
        Task {
            guard await AVAudioApplication.requestRecordPermission() else {
                problem = "Microphone is off. Turn it on in Settings, CC Yapboard."
                return
            }
            do {
                let session = AVAudioSession.sharedInstance()
                try session.setCategory(.record, mode: .default)
                try session.setActive(true)
                let url = FileManager.default.temporaryDirectory.appendingPathComponent("yap.wav")
                let recorder = try AVAudioRecorder(url: url, settings: [
                    AVFormatIDKey: kAudioFormatLinearPCM, AVSampleRateKey: 16000, AVNumberOfChannelsKey: 1,
                    AVLinearPCMBitDepthKey: 16, AVLinearPCMIsFloatKey: false])
                recorder.isMeteringEnabled = true
                guard recorder.record() else { throw CocoaError(.fileWriteUnknown) }
                self.recorder = recorder
                transcript = nil
                phase = .recording
                seconds = 0
                UIApplication.shared.isIdleTimerDisabled = true
                meter = Timer.scheduledTimer(withTimeInterval: 0.08, repeats: true) { [weak self] _ in
                    Task { @MainActor in self?.readMeter() }
                }
            } catch {
                problem = "Couldn't start recording: \(error.localizedDescription)"
            }
        }
    }

    private func readMeter() {
        guard let recorder, phase == .recording else { return }
        recorder.updateMeters()
        level = max(0, min(1, (Double(recorder.averagePower(forChannel: 0)) + 50) / 45))
        seconds = Int(recorder.currentTime)
    }

    private func endRecording() -> URL? {
        meter?.invalidate()
        let url = recorder?.url
        recorder?.stop()
        recorder = nil
        level = 0
        UIApplication.shared.isIdleTimerDisabled = false
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        return url
    }

    func stopRecording() {
        guard let url = endRecording() else { return }
        guard seconds >= 1 else { phase = .idle; problem = "That was too short. Hold the thought a second longer."; return }
        transcribe(url)
    }

    func cancelRecording() { _ = endRecording(); phase = .idle; fromKeyboard = false }

    // MARK: Transcribing

    func importFile(_ url: URL) {
        problem = nil
        Task {
            let access = url.startAccessingSecurityScopedResource()
            defer { if access { url.stopAccessingSecurityScopedResource() } }
            do {
                let copy = FileManager.default.temporaryDirectory.appendingPathComponent("import-\(UUID().uuidString)").appendingPathExtension(url.pathExtension)
                try FileManager.default.copyItem(at: url, to: copy)
                fromKeyboard = false
                transcribe(try await Self.audio(from: copy))
            } catch {
                problem = "Couldn't open that file: \(error.localizedDescription)"
            }
        }
    }

    /// Pulls the sound out of a video; plain audio passes straight through.
    private static func audio(from url: URL) async throws -> URL {
        let asset = AVURLAsset(url: url)
        guard try await !asset.loadTracks(withMediaType: .video).isEmpty else { return url }
        guard let export = AVAssetExportSession(asset: asset, presetName: AVAssetExportPresetAppleM4A) else { throw CocoaError(.fileReadUnsupportedScheme) }
        let out = url.deletingPathExtension().appendingPathExtension("sound.m4a")
        export.outputURL = out
        export.outputFileType = .m4a
        await export.export()
        if let error = export.error { throw error }
        return out
    }

    func download() {
        guard !phase.busy, phase != .recording else { return }
        let back = phase
        Task { if await prepare() { phase = back } }
    }

    private func prepare() async -> Bool {
        phase = .loading(installed.contains(model) ? 1 : 0)
        do {
            try await scribe.prepare(model) { value in
                Task { @MainActor [weak self] in
                    if case .loading = self?.phase { self?.phase = .loading(value) }
                }
            }
            refreshInstalled()
            return true
        } catch {
            phase = .idle
            let failure = error as NSError
            let stage = Scribe.bundled(model) == nil ? "setup" : "offline load"
            problem = "\(model.name) \(stage) failed. \(failure.localizedDescription) (\(failure.domain) \(failure.code)). Try the other model under Accuracy."
            return false
        }
    }

    private func transcribe(_ url: URL) {
        // Lets a short clip finish if the user swipes back to their chat early.
        let background = UIApplication.shared.beginBackgroundTask()
        Task {
            defer { UIApplication.shared.endBackgroundTask(background) }
            guard await prepare() else { return }
            phase = .transcribing("")
            do {
                let result = try await scribe.transcribe(url, language: language.isEmpty ? nil : language) { text in
                    Task { @MainActor [weak self] in
                        if case .transcribing = self?.phase { self?.phase = .transcribing(text) }
                    }
                }
                guard !result.text.isEmpty else {
                    phase = .idle
                    problem = "Didn't catch any words in that."
                    return
                }
                transcript = result
                phase = .done
                if fromKeyboard { SharedStore.handoff = Handoff(text: result.text) }
                await cook()
            } catch {
                phase = .idle
                problem = "Transcription failed: \(error.localizedDescription)"
            }
        }
    }

    func cook() async {
        guard let text = transcript?.text else { return }
        take += 1
        genZ = Converter(settings).cook(text, take: take)
        let better = await SmartCook.cook(text, settings: settings, take: take)
        if transcript?.text == text { genZ = better }
    }

    func sendToKeyboard() { if let text = transcript?.text { SharedStore.handoff = Handoff(text: text) } }

    func exportFile(srt: Bool, slang: Bool) -> URL? {
        guard let transcript else { return nil }
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(srt ? "transcript.srt" : "transcript.txt")
        try? (srt ? transcript.srt : slang ? genZ : transcript.text).write(to: url, atomically: true, encoding: .utf8)
        return url
    }
}
