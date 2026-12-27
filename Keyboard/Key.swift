import UIKit

final class Key: UIControl {
    enum Style { case letter, tool, cook }

    let title = UILabel()
    private let icon = UIImageView()
    private let fill: UIColor
    private let ink: UIColor
    var onPress: (() -> Void)?
    var selectedFill: UIColor?
    override var isSelected: Bool { didSet { paint() } }
    override var isHighlighted: Bool { didSet { paint() } }

    init(_ text: String, symbol: String? = nil, label: String? = nil, style: Style = .letter, font: UIFont? = nil) {
        switch style {
        case .letter: fill = Brand.ash; ink = Brand.bone
        case .tool: fill = Brand.coal; ink = Brand.bone
        case .cook: fill = Brand.red; ink = Brand.black
        }
        super.init(frame: .zero)
        title.text = text
        title.textAlignment = .center
        title.font = font ?? .systemFont(ofSize: style == .letter ? 23 : 16, weight: style == .letter ? .regular : .semibold)
        title.adjustsFontSizeToFitWidth = true
        title.minimumScaleFactor = 0.7
        if let symbol {
            icon.image = UIImage(systemName: symbol, withConfiguration: UIImage.SymbolConfiguration(pointSize: 18, weight: .semibold))
            icon.contentMode = .center
        }
        layer.cornerRadius = 9
        layer.cornerCurve = .continuous
        addSubview(title)
        addSubview(icon)
        isAccessibilityElement = true
        accessibilityLabel = label ?? text
        accessibilityTraits = style == .letter ? .keyboardKey : .button
        addTarget(self, action: #selector(down), for: .touchDown)
        paint()
    }
    required init?(coder: NSCoder) { fatalError() }

    func setSymbol(_ name: String) {
        icon.image = UIImage(systemName: name, withConfiguration: UIImage.SymbolConfiguration(pointSize: 18, weight: .semibold))
    }

    @objc private func down() { UIDevice.current.playInputClick(); onPress?() }
    override func accessibilityActivate() -> Bool { onPress?(); return true }

    private func paint() {
        let on = isSelected ? (selectedFill ?? Brand.bone) : fill
        let text = isSelected ? Brand.black : ink
        backgroundColor = isHighlighted ? (on == Brand.ash || on == Brand.coal ? Brand.red : Brand.bone) : on
        let shown = isHighlighted ? Brand.black : text
        title.textColor = shown
        icon.tintColor = shown
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        title.frame = bounds.insetBy(dx: 3, dy: 0)
        icon.frame = bounds
    }

    // Taps in the gaps between keys still land on the nearest key.
    override func point(inside point: CGPoint, with event: UIEvent?) -> Bool {
        bounds.insetBy(dx: -3, dy: -5).contains(point)
    }
}

final class YapInputView: UIInputView, UIInputViewAudioFeedback {
    var enableInputClicksWhenVisible: Bool { true }
    var onLayout: ((CGRect) -> Void)?
    override func layoutSubviews() { super.layoutSubviews(); onLayout?(bounds) }
}
