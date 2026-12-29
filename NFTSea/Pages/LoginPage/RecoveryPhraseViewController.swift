import UIKit

/// Shows a new wallet's recovery phrase, once. The phrase is held only by this screen.
class RecoveryPhraseViewController: UIViewController {

    private let phrase: String
    private let onFinish: () -> Void
    private let backedUpSwitch = UISwitch()
    private let continueButton = Theme.button("Continue")
    private let phraseLabel = Theme.label("", size: 20, bold: true)
    private let hiddenNotice = Theme.label("Hidden while the screen is being recorded.", size: 16, color: Theme.secondaryText)

    init(phrase: String, onFinish: @escaping () -> Void) {
        self.phrase = phrase
        self.onFinish = onFinish
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = Theme.background
        // The phrase can't be shown again, so don't let a swipe dismiss it.
        isModalInPresentation = true

        let words = phrase.split(separator: " ")
        phraseLabel.text = words.enumerated().map { "\($0.offset + 1). \($0.element)" }.joined(separator: "   ")
        phraseLabel.accessibilityIdentifier = "recoveryPhrase"

        let box = UIStackView(arrangedSubviews: [phraseLabel, hiddenNotice])
        box.isLayoutMarginsRelativeArrangement = true
        box.layoutMargins = UIEdgeInsets(top: 20, left: 20, bottom: 20, right: 20)
        box.backgroundColor = Theme.field
        box.layer.cornerRadius = 12

        let backedUpLabel = Theme.label("I wrote these words down", size: 16)
        backedUpSwitch.onTintColor = Theme.accent
        backedUpSwitch.accessibilityLabel = backedUpLabel.text
        backedUpSwitch.accessibilityIdentifier = "backedUpSwitch"
        backedUpSwitch.addTarget(self, action: #selector(backedUpChanged), for: .valueChanged)
        backedUpLabel.isAccessibilityElement = false
        let confirmRow = UIStackView(arrangedSubviews: [backedUpLabel, backedUpSwitch])
        confirmRow.alignment = .center

        continueButton.isEnabled = false
        continueButton.addTarget(self, action: #selector(continuePressed), for: .touchUpInside)

        let stack = UIStackView(arrangedSubviews: [
            Theme.label("Your recovery phrase", size: 26, bold: true),
            Theme.label("Write these 12 words down in order and keep them offline. They are the only way to restore this wallet, and the app won't show them again.", size: 16, color: Theme.secondaryText),
            box,
            Theme.label("Anyone who has these words controls the wallet. NFT Sea will never ask you for them, except on its own import screen.", size: 14, color: Theme.secondaryText),
            confirmRow,
            continueButton,
        ])
        stack.axis = .vertical
        stack.spacing = 20
        view.addScrollingStack(stack)

        NotificationCenter.default.addObserver(self, selector: #selector(captureChanged), name: UIScreen.capturedDidChangeNotification, object: nil)
        captureChanged()
    }

    @objc private func captureChanged() {
        phraseLabel.isHidden = UIScreen.main.isCaptured
        hiddenNotice.isHidden = !UIScreen.main.isCaptured
    }

    @objc private func backedUpChanged() {
        continueButton.isEnabled = backedUpSwitch.isOn
    }

    @objc private func continuePressed() {
        onFinish()
    }
}
