import SwiftUI
import UniformTypeIdentifiers
import YapSpeech

struct TalkView: View {
    @EnvironmentObject var model: AppModel
    @State private var importing = false
    @State private var slang = true
    @State private var copied = false
    @State private var sent = false

    var body: some View {
        Page(title: "Run your mouth") {
            Card { stage }
            if let problem = model.problem {
                Label(problem, systemImage: "exclamationmark.triangle.fill")
                    .font(.callout).foregroundStyle(Color.ccBone)
            }
            if model.phase == .done, model.transcript != nil { result }
            options
        }
        .fileImporter(isPresented: $importing, allowedContentTypes: [.audio, .movie]) { picked in
            if case .success(let url) = picked { model.importFile(url) }
        }
        .onChange(of: model.transcript) { copied = false; sent = false }
    }

    @ViewBuilder private var stage: some View {
        switch model.phase {
        case .idle, .done:
            Button { model.fromKeyboard = false; model.startRecording() } label: {
                Label(model.phase == .done ? "Record again" : "Start talking", systemImage: "mic.fill")
            }
            .buttonStyle(RedButton())
            Button { importing = true } label: { Label("Pick an audio or video file", systemImage: "folder.fill") }
                .buttonStyle(DarkButton())
        case .recording:
            HStack {
                Text("Listening").font(.cc(26)).foregroundStyle(Color.ccBone)
                Spacer()
                Text(String(format: "%d:%02d", model.seconds / 60, model.seconds % 60))
                    .font(.title2.monospacedDigit().weight(.semibold)).foregroundStyle(Color.ccBone)
            }
            GeometryReader { box in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.ccAsh)
                    Capsule().fill(Color.ccRed).frame(width: max(14, box.size.width * model.level))
                }
            }
            .frame(height: 14)
            .accessibilityHidden(true)
            Button("Done talking") { model.stopRecording() }.buttonStyle(RedButton())
            Button("Cancel") { model.cancelRecording() }.buttonStyle(DarkButton())
        case .loading(let value):
            if value < 1 {
                Text("Downloading the speech model").font(.cc(24)).foregroundStyle(Color.ccBone)
                ProgressView(value: value)
                Text("\(Int(value * 100))%. One time only, then it works offline.").font(.callout).foregroundStyle(Color.ccSmoke)
            } else {
                HStack(spacing: 14) {
                    ProgressView()
                    Text("Waking up the speech model").font(.cc(24)).foregroundStyle(Color.ccBone)
                }
                Text("The first time is the slow one. Keep the app open.").font(.callout).foregroundStyle(Color.ccSmoke)
            }
        case .transcribing(let text):
            HStack(spacing: 14) {
                ProgressView()
                Text("Writing it down").font(.cc(24)).foregroundStyle(Color.ccBone)
            }
            if !text.isEmpty { Text(text).foregroundStyle(Color.ccSmoke).lineLimit(4) }
        }
    }

    private var result: some View {
        Card {
            if model.fromKeyboard {
                Label("Swipe back to your chat and tap Drop it", systemImage: "arrow.uturn.backward")
                    .font(.body.weight(.semibold)).foregroundStyle(Color.ccBone)
            }
            Picker("Version", selection: $slang) {
                Text("Gen Z").tag(true)
                Text("What I said").tag(false)
            }
            .pickerStyle(.segmented)
            Text(slang ? model.genZ : model.transcript?.text ?? "")
                .font(.title3).foregroundStyle(Color.ccBone).textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
            Button(copied ? "Copied" : "Copy") {
                UIPasteboard.general.string = slang ? model.genZ : model.transcript?.text
                copied = true
            }
            .buttonStyle(RedButton())
            HStack(spacing: 10) {
                Button(sent ? "Sent" : "To keyboard") { model.sendToKeyboard(); sent = true }.buttonStyle(DarkButton())
                Menu {
                    if let url = model.exportFile(srt: false, slang: slang) { ShareLink("Text file", item: url) }
                    if model.transcript?.segments.isEmpty == false, let url = model.exportFile(srt: true, slang: false) {
                        ShareLink("Subtitles (SRT)", item: url)
                    }
                    Button("New Gen Z take") { Task { await model.cook() } }
                } label: { Text("More") }
                    .buttonStyle(DarkButton())
            }
        }
    }

    private var options: some View {
        Card {
            Text("Accuracy").font(.cc(22)).foregroundStyle(Color.ccBone)
            ForEach(YapModel.allCases) { choice in
                Button { model.model = choice } label: {
                    HStack(spacing: 12) {
                        Image(systemName: model.model == choice ? "checkmark.circle.fill" : "circle")
                            .font(.title2).foregroundStyle(model.model == choice ? Color.ccRed : Color.ccSmoke)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(choice.name).font(.body.weight(.semibold)).foregroundStyle(Color.ccBone)
                            Text(choice.detail).font(.footnote).foregroundStyle(Color.ccSmoke)
                        }
                        Spacer()
                        if model.installed.contains(choice) {
                            Text("Ready").font(.footnote.weight(.semibold)).foregroundStyle(Color.ccBone)
                        }
                    }
                    .frame(minHeight: 44)
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(model.model == choice ? .isSelected : [])
            }
            if !model.installed.contains(model.model) {
                Button("Download it now") { model.download() }.buttonStyle(DarkButton())
            }
            HStack {
                Text("Language").foregroundStyle(Color.ccBone)
                Spacer()
                Picker("Language", selection: $model.language) {
                    Text("Detect it").tag("")
                    Text("English").tag("en")
                    Text("Spanish").tag("es")
                }
            }
            Text("Your voice is turned into text on this iPhone and never uploaded.")
                .font(.footnote).foregroundStyle(Color.ccSmoke)
        }
        .disabled(model.phase.busy || model.phase == .recording)
    }
}
