<img src="docs/cc.png" width="96" alt="CC with horns">

# CC Yapboard

By **[Cutthroat Carnivore](https://suno.com/@cutthroatcarnivore)**

An iPhone keyboard that turns what you type or say into Gen Z.

![Yapboard's keyboard, voice screen, transcript and vibe settings](docs/screens.png)

## Install

1. Download [CC-Yapboard-Offline-1.0.1.ipa](https://github.com/CutthroatCarnivore/CC-Yapboard/releases/download/v1.0.1/CC-Yapboard-Offline-1.0.1.ipa) (583 MiB). Both speech models are included.
2. Sign and install it with Feather, Sideloadly or AltStore. It needs iOS 17 or newer.
3. On the iPhone: **Settings**, **General**, **Keyboard**, **Keyboards**, **Add New Keyboard**, **CC Yapboard**.
4. Tap **CC Yapboard** in that list and turn on **Allow Full Access**. The mic key needs it.
5. In any chat, hold the globe key and pick Yapboard.

When you sign it, keep the keyboard extension. Some signers offer to strip extensions, and that removes the keyboard.

## Use it

- **Type like normal.** Words flip when you hit space. **Undo** brings back what you typed.
- **LET IT COOK** rewrites the whole message. With Apple Intelligence on, it uses Apple's on-device model. Otherwise it uses the slang list.
- **Mic key:** opens the app and starts listening. Tap **Done talking**, swipe back to your chat, tap **Drop it**. iOS doesn't let keyboards use the microphone, so the app has to do it.
- **Lowkey, Highkey, Unhinged** set how far it goes. On Unhinged, LET IT COOK picks an emoji that fits: 😭 💀 funny, 💔 letdown, 🫩 so done.
- **Lingo** tab: add your own swaps or turn off slang you hate.
- **Talk** tab: record, or pick an audio or video file. Export as text or SRT subtitles.

## How accurate is the transcription?

It runs OpenAI's Whisper Large v3 Turbo on the phone through [WhisperKit](https://github.com/argmaxinc/argmax-oss-swift). Measured on a Mac with the app's own code, on 40 LibriSpeech clips (678 words):

| Model | Model size | Words wrong |
|---|---|---|
| Most accurate | 626 MB | 3.7% |
| Quick | about 150 MB | 8.6% |

Those are clean audiobook recordings. Loud rooms, music and people talking over each other will do worse. Run it yourself with the **Build** workflow.

## Privacy

Nothing you type or say leaves the phone. The offline IPA includes the models and tokenizers. Standard source builds download models on first use.

## Build it

You need a Mac with Xcode 26 and [XcodeGen](https://github.com/yonaskolb/XcodeGen).

```
mkdir -p build && xcodegen && open Yapboard.xcodeproj
```

For an offline build, extract the SpeechModels folder from Payload/Yapboard.app in the offline release into the repository root. Run `bash build-offline.sh`. The standard tag workflow builds the smaller download-on-demand IPA.

## Credits

[WhisperKit](https://github.com/argmaxinc/argmax-oss-swift) by Argmax (MIT) and [Whisper](https://github.com/openai/whisper) by OpenAI (MIT). Accuracy clips are from [LibriSpeech](https://www.openslr.org/12) (CC BY 4.0). App built with Claude.
