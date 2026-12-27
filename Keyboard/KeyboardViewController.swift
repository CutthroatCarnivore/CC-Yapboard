import UIKit
import YapCore

final class KeyboardViewController: UIInputViewController {
    private enum Shift { case off, on, caps }

    private var settings = YapSettings()
    private var converter = Converter(YapSettings())
    private var buffer = YapBuffer()
    private var handoff: Handoff?
    private var take = 0
    private var cookID = 0
    private var cooking = false
    private var notice: String?
    private var shift = Shift.off
    private var lastShiftTap = Date.distantPast
    private var lastSpace = Date.distantPast
    private var numbers = false
    private let checker = UITextChecker()
    private var poll: Timer?
    private var repeatTimer: Timer?

    private let stripLabel = UILabel()
    private let stripText = UILabel()
    private let mic = Key("", symbol: "mic.fill", label: "Speak", style: .cook)
    private let leftAction = Key("Undo", style: .tool, font: Brand.display(16, .bold))
    private let rightAction = Key("Auto", style: .tool, font: Brand.display(16, .bold))
    private var vibes: [Key] = []
    private var rows: [[(key: Key, weight: CGFloat)]] = []
    private var shiftKey: Key?
    private var letterKeys: [Key] = []

    // MARK: Lifecycle

    override func loadView() {
        let root = YapInputView(frame: .zero, inputViewStyle: .keyboard)
        root.allowsSelfSizing = true
        root.backgroundColor = Brand.black
        root.onLayout = { [weak self] in self?.layout(in: $0) }
        view = root
        inputView = root
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        let height = view.heightAnchor.constraint(equalToConstant: 318)
        height.priority = .init(999)
        height.isActive = true

        stripLabel.font = .systemFont(ofSize: 12, weight: .semibold)
        stripLabel.textColor = Brand.smoke
        stripText.font = .systemFont(ofSize: 15, weight: .medium)
        stripText.textColor = Brand.bone
        [stripLabel, stripText, mic, leftAction, rightAction].forEach(view.addSubview)
        mic.onPress = { [weak self] in self?.talk() }
        leftAction.onPress = { [weak self] in self?.leftTapped() }
        rightAction.onPress = { [weak self] in self?.rightTapped() }

        vibes = Vibe.allCases.map { vibe in
            let key = Key(vibe.name, style: .tool, font: Brand.display(16, .heavy))
            key.onPress = { [weak self] in self?.change { $0.vibe = vibe } }
            view.addSubview(key)
            return key
        }
        reloadSettings()
        buildKeys()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        reloadSettings()
        checkHandoff()
        poll = Timer.scheduledTimer(withTimeInterval: 1.5, repeats: true) { [weak self] _ in self?.checkHandoff() }
        autoShift()
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        poll?.invalidate()
        repeatTimer?.invalidate()
    }

    override func textDidChange(_ textInput: UITextInput?) {
        super.textDidChange(textInput)
        if !hasText && !buffer.isEmpty { buffer.reset(); refresh() }
        autoShift()
    }

    private var hasText: Bool { !(textDocumentProxy.documentContextBeforeInput ?? "").isEmpty }

    // MARK: Settings and voice

    private func reloadSettings() {
        settings = SharedStore.settings
        converter = Converter(settings)
        refresh()
    }

    private func change(_ edit: (inout YapSettings) -> Void) {
        edit(&settings)
        SharedStore.settings = settings
        converter = Converter(settings)
        refresh()
    }

    private func checkHandoff() {
        let next = SharedStore.handoff
        if next != handoff { handoff = next; refresh() }
    }

    private func talk() {
        guard hasFullAccess else { return say("Turn on Full Access in Settings to use voice") }
        guard let url = URL(string: "ccyapboard://talk") else { return }
        // If the app opens, this keyboard goes away and nobody sees the hint.
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { [weak self] in
            if self?.view.window != nil { self?.say("Open CC Yapboard and tap Start talking") }
        }
        // iOS bars keyboards from the microphone, so the app does the listening.
        var responder: UIResponder? = self
        while let current = responder {
            if let app = current as? UIApplication {
                // UIApplication.open is hidden from extensions at compile time but works here.
                typealias Open = @convention(c) (AnyObject, Selector, NSURL, NSDictionary, AnyObject?) -> Void
                let selector = NSSelectorFromString("openURL:options:completionHandler:")
                if app.responds(to: selector), let method = app.method(for: selector) {
                    unsafeBitCast(method, to: Open.self)(app, selector, url as NSURL, NSDictionary(), nil)
                    return
                }
            }
            responder = current.next
        }
        extensionContext?.open(url)
    }

    private func leftTapped() {
        if let handoff {
            syncBuffer()
            let text = handoff.text + " "
            if settings.auto {
                // Dropped as one block so Undo brings the real words back.
                let before = buffer.shown, raw = buffer.raw
                apply(buffer.replaceAll(original: raw + text, with: before + converter.convert(text)))
            } else {
                apply(buffer.type(text, with: converter))
            }
            clearHandoff()
        } else if buffer.canUndo {
            cookID += 1; cooking = false
            apply(buffer.undo())
        }
        refresh()
    }

    private func rightTapped() {
        if handoff != nil { clearHandoff(); refresh() } else { change { $0.auto.toggle() } }
    }

    private func clearHandoff() { handoff = nil; SharedStore.handoff = nil }

    private func say(_ text: String) {
        notice = text
        refresh()
        DispatchQueue.main.asyncAfter(deadline: .now() + 4) { [weak self] in
            guard self?.notice == text else { return }
            self?.notice = nil
            self?.refresh()
        }
    }

    // MARK: Typing

    private func apply(_ edit: Edit) {
        for _ in 0..<edit.delete { textDocumentProxy.deleteBackward() }
        if !edit.insert.isEmpty { textDocumentProxy.insertText(edit.insert) }
    }

    private func syncBuffer() {
        if !buffer.matches(context: textDocumentProxy.documentContextBeforeInput) { buffer.reset() }
    }

    private func type(_ letter: String) {
        cancelCook()
        syncBuffer()
        let text = shift == .off ? letter : letter.uppercased()
        if letter.first.map({ ".,!?".contains($0) }) == true { correctLastWord() }
        apply(buffer.type(text, with: converter))
        if shift == .on { shift = .off; paintShift() }
        refresh()
    }

    private func space() {
        cancelCook()
        syncBuffer()
        let doubled = Date().timeIntervalSince(lastSpace) < 0.35 && buffer.raw.hasSuffix(" ")
            && (buffer.raw.dropLast().last?.isLetter ?? false)
        lastSpace = Date()
        if doubled {
            apply(buffer.backspace(with: converter))
            apply(buffer.type(". ", with: converter))
        } else {
            correctLastWord()
            apply(buffer.type(" ", with: converter))
        }
        if numbers { numbers = false; buildKeys() }
        autoShift()
        refresh()
    }

    private func delete() {
        cancelCook()
        syncBuffer()
        apply(buffer.backspace(with: converter))
        refresh()
    }

    private func correctLastWord() {
        guard settings.autocorrect else { return }
        let word = buffer.lastWord
        guard word.count >= 3, word.allSatisfy({ $0.isLetter || $0 == "'" }), !knownSlang.contains(word.lowercased()) else { return }
        let range = NSRange(location: 0, length: (word as NSString).length)
        guard checker.rangeOfMisspelledWord(in: word, range: range, startingAt: 0, wrap: false, language: "en_US").location != NSNotFound,
              let best = checker.guesses(forWordRange: range, in: word, language: "en_US")?.first,
              abs(best.count - word.count) <= 2, best.first?.lowercased() == word.first?.lowercased() else { return }
        apply(buffer.fixLastWord(to: best, with: converter))
    }

    private lazy var knownSlang: Set<String> = {
        var words = Set(Lingo.all.flatMap { $0.to.lowercased().split(separator: " ").map(String.init) })
        words.formUnion(["lol", "lmao", "omg", "bruh", "bro", "yall", "y'all", "ain't", "gonna", "wanna", "finna", "sheesh", "skibidi", "itg", "itgmania", "stepmania", "suno"])
        return words
    }()

    // MARK: Let it cook

    private func cancelCook() {
        if cooking { cookID += 1; cooking = false }
    }

    private func cook() {
        syncBuffer()
        if buffer.isEmpty, let context = textDocumentProxy.documentContextBeforeInput { buffer.adopt(context) }
        let original = buffer.raw
        guard !original.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return say("Type something first") }
        cookID += 1
        take += 1
        let id = cookID, turn = take, settings = settings
        let quick = converter.cook(original, take: turn)
        guard SmartCook.isAvailable else { return serve(quick, for: original, id: id) }
        cooking = true
        refresh()
        Task { [weak self] in
            let text = await SmartCook.cook(original, settings: settings, take: turn)
            await MainActor.run { self?.serve(text, for: original, id: id) }
        }
        // Never leave the user waiting on the model.
        DispatchQueue.main.asyncAfter(deadline: .now() + 6) { [weak self] in self?.serve(quick, for: original, id: id) }
    }

    private func serve(_ text: String, for original: String, id: Int) {
        guard id == cookID else { return }
        cookID += 1
        cooking = false
        if buffer.matches(context: textDocumentProxy.documentContextBeforeInput) {
            apply(buffer.replaceAll(original: original, with: text))
        }
        refresh()
    }

    // MARK: Drawing

    private func refresh() {
        for (key, vibe) in zip(vibes, Vibe.allCases) { key.isSelected = vibe == settings.vibe }
        rightAction.selectedFill = Brand.red
        leftAction.selectedFill = Brand.red
        if let handoff {
            stripLabel.text = "You said"
            stripText.text = handoff.text
            leftAction.title.text = "Drop it"; leftAction.isSelected = true
            rightAction.title.text = "Toss"; rightAction.isSelected = false
        } else {
            leftAction.title.text = "Undo"; leftAction.isSelected = false
            rightAction.title.text = settings.auto ? "Auto on" : "Auto off"; rightAction.isSelected = settings.auto
            if cooking {
                stripLabel.text = "Hold up"; stripText.text = "Cooking…"
            } else if buffer.isEmpty {
                stripLabel.text = "Cutthroat Carnivore"; stripText.text = "Type or talk like normal"
            } else if settings.auto || buffer.canUndo {
                stripLabel.text = "You typed"; stripText.text = buffer.raw
            } else {
                stripLabel.text = "Let it cook for"; stripText.text = converter.convert(buffer.raw)
            }
        }
        if let notice { stripLabel.text = "Heads up"; stripText.text = notice }
        stripText.lineBreakMode = notice == nil && handoff == nil ? .byTruncatingHead : .byTruncatingTail
        leftAction.alpha = handoff != nil || buffer.canUndo ? 1 : 0.55
        leftAction.accessibilityLabel = leftAction.title.text
        rightAction.accessibilityLabel = rightAction.title.text
    }

    private func buildKeys() {
        rows.flatMap { $0 }.forEach { $0.key.removeFromSuperview() }
        letterKeys = []
        func plain(_ text: String) -> [(key: Key, weight: CGFloat)] {
            text.map { ch in
                let key = Key(String(ch))
                key.onPress = { [weak self] in self?.type(String(ch)) }
                if !numbers { letterKeys.append(key) }
                return (key, 1)
            }
        }
        let backspace = Key("", symbol: "delete.left", label: "Delete", style: .tool)
        backspace.onPress = { [weak self] in self?.startDeleting() }
        for event in [UIControl.Event.touchUpInside, .touchUpOutside, .touchCancel, .touchDragExit] {
            backspace.addTarget(self, action: #selector(stopDeleting), for: event)
        }
        if numbers {
            rows = [plain("1234567890"), plain("-/:;()$&@\""), plain("#%*+=,?!'") + [(backspace, 1.35)]]
            shiftKey = nil
        } else {
            let shiftKey = Key("", symbol: "shift", label: "Shift", style: .tool)
            shiftKey.onPress = { [weak self] in self?.shiftTapped() }
            self.shiftKey = shiftKey
            rows = [plain("qwertyuiop"), plain("asdfghjkl"), [(shiftKey, 1.35)] + plain("zxcvbnm") + [(backspace, 1.35)]]
        }
        var last: [(key: Key, weight: CGFloat)] = []
        let mode = Key(numbers ? "ABC" : "123", label: numbers ? "Letters" : "Numbers", style: .tool)
        mode.onPress = { [weak self] in
            guard let self else { return }
            numbers.toggle()
            // Rebuilding mid-touch would drop the key being pressed.
            DispatchQueue.main.async { self.buildKeys() }
        }
        last.append((mode, 1.3))
        if needsInputModeSwitchKey {
            let globe = Key("", symbol: "globe", label: "Next keyboard", style: .tool)
            globe.addTarget(self, action: #selector(handleInputModeList(from:with:)), for: .allTouchEvents)
            last.append((globe, 1.1))
        }
        let space = Key("space", label: "space", font: .systemFont(ofSize: 16))
        space.onPress = { [weak self] in self?.space() }
        let period = Key(".", label: "Period")
        period.onPress = { [weak self] in self?.type(".") }
        let enter = Key("", symbol: "return", label: "Return", style: .tool)
        enter.onPress = { [weak self] in
            self?.cancelCook()
            self?.textDocumentProxy.insertText("\n")
            self?.buffer.reset()
            self?.refresh()
        }
        let cook = Key("LET IT COOK", label: "Let it cook", style: .cook, font: Brand.display(18))
        cook.onPress = { [weak self] in self?.cook() }
        last += [(space, needsInputModeSwitchKey ? 2.6 : 3.7), (period, 0.9), (enter, 1.1), (cook, 3)]
        rows.append(last)
        rows.flatMap { $0 }.forEach { view.addSubview($0.key) }
        paintShift()
        layout(in: view.bounds)
    }

    private func layout(in bounds: CGRect) {
        guard bounds.width > 0 else { return }
        let side: CGFloat = 4, gap: CGFloat = 6
        let area = bounds.inset(by: UIEdgeInsets(top: 0, left: view.safeAreaInsets.left + side, bottom: 0, right: view.safeAreaInsets.right + side))
        var y: CGFloat = 8
        mic.frame = CGRect(x: area.minX, y: y, width: 46, height: 44)
        rightAction.frame = CGRect(x: area.maxX - 70, y: y, width: 70, height: 44)
        leftAction.frame = CGRect(x: rightAction.frame.minX - gap - 60, y: y, width: 60, height: 44)
        let textX = mic.frame.maxX + 10
        stripLabel.frame = CGRect(x: textX, y: y + 3, width: leftAction.frame.minX - textX - 8, height: 16)
        stripText.frame = CGRect(x: textX, y: y + 20, width: leftAction.frame.minX - textX - 8, height: 21)
        y += 44 + 8
        let third = (area.width - 2 * gap) / 3
        for (i, key) in vibes.enumerated() {
            key.frame = CGRect(x: area.minX + CGFloat(i) * (third + gap), y: y, width: third, height: 36)
        }
        y += 36 + 10
        let unit = (area.width - 9 * gap) / 10
        let rowGap: CGFloat = 9
        let height = max(36, (bounds.height - y - 6 - 3 * rowGap) / 4)
        for (index, row) in rows.enumerated() {
            let gaps = CGFloat(row.count - 1) * gap
            let weight = row.reduce(0) { $0 + $1.weight }
            // Letter rows keep one key width; the last rows stretch to the edges.
            let size = index < 2 ? unit : (area.width - gaps) / weight
            var x = area.midX - (size * weight + gaps) / 2
            for item in row {
                item.key.frame = CGRect(x: x, y: y, width: size * item.weight, height: height)
                x += size * item.weight + gap
            }
            y += height + rowGap
        }
    }

    // MARK: Shift and delete

    private func shiftTapped() {
        if shift == .on, Date().timeIntervalSince(lastShiftTap) < 0.35 { shift = .caps }
        else { shift = shift == .off ? .on : .off }
        lastShiftTap = Date()
        paintShift()
    }

    /// Lowkey keeps normal capitals; the other vibes text in lowercase.
    private func autoShift() {
        guard settings.vibe == .lowkey, shift != .caps, !numbers else { return }
        let text = (textDocumentProxy.documentContextBeforeInput ?? "")
        let trimmed = text.trimmingCharacters(in: .whitespaces)
        let start = text.isEmpty || text.hasSuffix("\n") || (text.hasSuffix(" ") && (trimmed.last.map { ".!?".contains($0) } ?? true))
        shift = start ? .on : .off
        paintShift()
    }

    private func paintShift() {
        shiftKey?.isSelected = shift != .off
        shiftKey?.setSymbol(shift == .caps ? "capslock.fill" : shift == .on ? "shift.fill" : "shift")
        for key in letterKeys {
            let text = key.title.text ?? ""
            key.title.text = shift == .off ? text.lowercased() : text.uppercased()
        }
    }

    private func startDeleting() {
        delete()
        repeatTimer?.invalidate()
        repeatTimer = Timer.scheduledTimer(withTimeInterval: 0.45, repeats: false) { [weak self] _ in
            self?.repeatTimer = Timer.scheduledTimer(withTimeInterval: 0.07, repeats: true) { _ in self?.delete() }
        }
    }

    @objc private func stopDeleting() { repeatTimer?.invalidate() }
}
