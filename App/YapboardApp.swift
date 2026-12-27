import SwiftUI

@main
struct YapboardApp: App {
    @StateObject private var model = AppModel()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(model)
                .preferredColorScheme(.dark)
                .tint(.ccRed)
                .onOpenURL { url in
                    if url.host == "talk" { model.talkFromKeyboard() }
                }
        }
    }
}

struct RootView: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        TabView(selection: $model.tab) {
            TalkView().tabItem { Label("Talk", systemImage: "mic.fill") }.tag(Tab.talk)
            VibeView().tabItem { Label("Vibe", systemImage: "flame.fill") }.tag(Tab.vibe)
            LingoView().tabItem { Label("Lingo", systemImage: "text.bubble.fill") }.tag(Tab.lingo)
            SetupView().tabItem { Label("Setup", systemImage: "keyboard.fill") }.tag(Tab.setup)
        }
    }
}

struct Header: View {
    let title: String
    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.cc(40)).foregroundStyle(Color.ccBone)
                Text("Cutthroat Carnivore’s Yapboard").font(.subheadline).foregroundStyle(Color.ccSmoke)
            }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)
            Spacer()
            Image("Logo").resizable().scaledToFit().frame(width: 56, height: 56).accessibilityHidden(true)
        }
    }
}

struct Page<Content: View>: View {
    let title: String
    @ViewBuilder let content: Content
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Header(title: title)
                content
            }
            .padding(20)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(Color.ccBlack.ignoresSafeArea())
    }
}

struct Card<Content: View>: View {
    @ViewBuilder let content: Content
    var body: some View {
        VStack(alignment: .leading, spacing: 14) { content }
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.ccCoal, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }
}

struct RedButton: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.cc(19, .heavy))
            .foregroundStyle(Color.ccBlack)
            .frame(maxWidth: .infinity, minHeight: 50)
            .background(configuration.isPressed ? Color.ccBone : Color.ccRed, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

struct DarkButton: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.body.weight(.semibold))
            .foregroundStyle(Color.ccBone)
            .frame(maxWidth: .infinity, minHeight: 50)
            .background(Color.ccAsh.opacity(configuration.isPressed ? 0.6 : 1), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}
