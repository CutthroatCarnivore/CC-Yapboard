import SwiftUI
import YapCore

struct VibeView: View {
    @EnvironmentObject var model: AppModel
    private let sample = "I'm really tired, going to bed"

    var body: some View {
        Page(title: "Pick your vibe") {
            Text("You type: “\(sample)”").foregroundStyle(Color.ccSmoke)
            ForEach(Vibe.allCases, id: \.self) { vibe in
                let on = model.settings.vibe == vibe
                Button { model.settings.vibe = vibe } label: {
                    HStack(spacing: 14) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(vibe.name).font(.cc(24))
                            Text(preview(vibe)).font(.callout).multilineTextAlignment(.leading)
                        }
                        Spacer()
                        Image(systemName: on ? "checkmark.circle.fill" : "circle").font(.title2)
                    }
                    .foregroundStyle(on ? Color.ccBlack : Color.ccBone)
                    .padding(18)
                    .background(on ? Color.ccRed : Color.ccCoal, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(on ? .isSelected : [])
            }
            Card {
                Toggle("Convert as I type", isOn: $model.settings.auto)
                Toggle("Fix my typos", isOn: $model.settings.autocorrect)
                Toggle("Keep names capitalized", isOn: $model.settings.keepNames)
                Toggle("Emoji on Unhinged", isOn: $model.settings.emoji)
            }
            .foregroundStyle(Color.ccBone)
            Card {
                Text("Emoji cheat sheet").font(.cc(22)).foregroundStyle(Color.ccBone)
                meaning("😭", "I’m weak", "It’s hilarious, or you’re being dramatic: “I’m so hungry 😭”")
                meaning("💀", "I’m dead", "It’s funny, or secondhand embarrassment: “bro really said that 💀”")
                meaning("💔", "Damn, bro", "Something small and tragic: “they out of Ghost grape 💔”")
                meaning(Mood.tiredFace, "I’m so done", "Burned out, or not this again: “he’s yapping again \(Mood.tiredFace)”")
                Text("Let it cook picks the one that fits. Serious messages don’t get one.")
                    .font(.footnote).foregroundStyle(Color.ccSmoke)
            }
            Text(SmartCook.isAvailable
                 ? "Let it cook uses Apple Intelligence on this iPhone to rewrite the whole message."
                 : "Turn on Apple Intelligence and Let it cook rewrites the whole message. Without it, you get the slang list.")
                .font(.footnote).foregroundStyle(Color.ccSmoke)
        }
        .onAppear { model.reload() }
    }

    private func meaning(_ emoji: String, _ name: String, _ use: String) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Text(emoji).font(.system(size: 32))
            VStack(alignment: .leading, spacing: 2) {
                Text(name).font(.body.weight(.semibold)).foregroundStyle(Color.ccBone)
                Text(use).font(.footnote).foregroundStyle(Color.ccSmoke)
            }
        }
        .accessibilityElement(children: .combine)
    }

    private func preview(_ vibe: Vibe) -> String {
        var settings = model.settings
        settings.vibe = vibe
        return Converter(settings).cook(sample)
    }
}

struct LingoView: View {
    @EnvironmentObject var model: AppModel
    @State private var from = ""
    @State private var to = ""
    @State private var search = ""

    private var entries: [LingoEntry] {
        Lingo.all.filter { entry in
            search.isEmpty || entry.to.localizedCaseInsensitiveContains(search)
                || entry.from.contains { $0.localizedCaseInsensitiveContains(search) }
        }
    }

    var body: some View {
        Page(title: "Your lingo") {
            Card {
                field("When I type", "hungry", $from)
                field("Make it", "starving fr", $to)
                Button("Add to my lingo", action: add).buttonStyle(RedButton())
                    .disabled(trim(from).isEmpty || trim(to).isEmpty)
                ForEach(model.settings.custom) { word in
                    HStack {
                        VStack(alignment: .leading) {
                            Text(word.to).font(.cc(20)).foregroundStyle(Color.ccBone)
                            Text(word.from).font(.footnote).foregroundStyle(Color.ccSmoke)
                        }
                        Spacer()
                        Button { model.settings.custom.removeAll { $0.id == word.id } } label: {
                            Image(systemName: "trash.fill").frame(width: 44, height: 44)
                        }
                        .accessibilityLabel("Remove \(word.to)")
                    }
                }
            }
            field("", "Search the slang", $search)
            Card {
                LazyVStack(spacing: 14) {
                    ForEach(entries) { entry in
                        Toggle(isOn: on(entry)) {
                            VStack(alignment: .leading, spacing: 2) {
                                HStack(spacing: 8) {
                                    Text(entry.to).font(.cc(20)).foregroundStyle(Color.ccBone)
                                    if entry.vibe != .lowkey {
                                        Text("\(entry.vibe.name)\(entry.vibe == .highkey ? " and up" : " only")").font(.caption).foregroundStyle(Color.ccSmoke)
                                    }
                                }
                                Text(entry.from.joined(separator: ", ")).font(.footnote).foregroundStyle(Color.ccSmoke)
                            }
                        }
                    }
                }
            }
        }
        .onAppear { model.reload() }
    }

    private func trim(_ s: String) -> String { s.trimmingCharacters(in: .whitespacesAndNewlines) }

    private func field(_ title: String, _ prompt: String, _ text: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            if !title.isEmpty { Text(title).font(.subheadline.weight(.semibold)).foregroundStyle(Color.ccBone) }
            TextField(title, text: text, prompt: Text(prompt).foregroundStyle(Color.ccSmoke))
                .textInputAutocapitalization(.never).autocorrectionDisabled()
                .padding(.horizontal, 14).frame(minHeight: 48)
                .background(Color.ccAsh, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                .foregroundStyle(Color.ccBone)
        }
    }

    private func add() {
        let word = CustomWord(from: trim(from), to: trim(to))
        model.settings.custom.removeAll { $0.id == word.id }
        model.settings.custom.insert(word, at: 0)
        from = ""; to = ""
    }

    private func on(_ entry: LingoEntry) -> Binding<Bool> {
        Binding(get: { !model.settings.off.contains(entry.to) },
                set: { if $0 { model.settings.off.remove(entry.to) } else { model.settings.off.insert(entry.to) } })
    }
}

struct SetupView: View {
    @State private var draft = ""

    var body: some View {
        Page(title: "You type. It yaps.") {
            Card {
                step(1, "Tap **Open Settings**, then **Keyboards**")
                step(2, "Turn on **Yapboard**")
                step(3, "Turn on **Allow Full Access** to use voice and save your vibe from the keyboard")
                step(4, "In any chat, hold the **globe** key and pick Yapboard")
                Text("Don’t see Keyboards? Go to General, Keyboard, Keyboards, Add New Keyboard, and pick CC Yapboard.")
                    .font(.footnote).foregroundStyle(Color.ccSmoke)
                Button("Open Settings") {
                    if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
                }
                .buttonStyle(RedButton())
            }
            Card {
                Text("Try it here").font(.cc(22)).foregroundStyle(Color.ccBone)
                TextField("Try it here", text: $draft, prompt: Text("Type something normal").foregroundStyle(Color.ccSmoke), axis: .vertical)
                    .accessibilityIdentifier("tryit")
                    .padding(14).frame(minHeight: 50)
                    .background(Color.ccAsh, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .foregroundStyle(Color.ccBone)
            }
            Text("Nothing you type or say is sent anywhere. The app only goes online to download the speech model.")
                .font(.footnote).foregroundStyle(Color.ccSmoke)
        }
    }

    private func step(_ number: Int, _ text: LocalizedStringKey) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 14) {
            Text("\(number)").font(.cc(26)).foregroundStyle(Color.ccRed).frame(width: 18)
            Text(text).foregroundStyle(Color.ccBone)
        }
    }
}
