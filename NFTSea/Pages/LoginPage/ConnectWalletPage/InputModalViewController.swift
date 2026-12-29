//
//  InputModalViewController.swift
//  NFTSea
//

import UIKit

class InputModalViewController: UIViewController, UITextViewDelegate {

    enum Kind: Int {
        case phrase, privateKey

        var hint: String {
            switch self {
            case .phrase: return "Recovery phrase, words separated by spaces"
            case .privateKey: return "Private key, 64 characters"
            }
        }
    }

    @IBOutlet weak var segControl: UISegmentedControl!
    @IBOutlet weak var importButton: UIButton!
    @IBOutlet weak var inputTextView: UITextView!
    @IBOutlet weak var dismissButton: UIButton!

    var kind: Kind = .phrase
    var onImport: (() -> Void)?

    private let hintLabel = Theme.label("", size: 14, color: UIColor(white: 0.2, alpha: 1))

    override func viewDidLoad() {
        super.viewDidLoad()

        segControl.setTitle("Recovery phrase", forSegmentAt: 0)
        segControl.setTitle("Private key", forSegmentAt: 1)
        segControl.selectedSegmentIndex = kind.rawValue

        inputTextView.layer.cornerRadius = 5
        inputTextView.textColor = .black
        inputTextView.delegate = self
        inputTextView.accessibilityIdentifier = "secretInput"
        // Keep the secret out of the keyboard's learned words and suggestions.
        inputTextView.autocorrectionType = .no
        inputTextView.spellCheckingType = .no
        inputTextView.autocapitalizationType = .none
        inputTextView.smartInsertDeleteType = .no
        inputTextView.keyboardType = .asciiCapable
        inputTextView.returnKeyType = .done

        hintLabel.isAccessibilityElement = false
        hintLabel.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(hintLabel)
        NSLayoutConstraint.activate([
            hintLabel.topAnchor.constraint(equalTo: inputTextView.topAnchor, constant: 8),
            hintLabel.leadingAnchor.constraint(equalTo: inputTextView.leadingAnchor, constant: 6),
            hintLabel.trailingAnchor.constraint(equalTo: inputTextView.trailingAnchor, constant: -6),
        ])

        importButton.layer.cornerRadius = 20
        updateHint()
    }

    @IBAction func didChangeSegment(_ sender: Any) {
        kind = Kind(rawValue: segControl.selectedSegmentIndex) ?? .phrase
        inputTextView.text = ""
        updateHint()
    }

    private func updateHint() {
        hintLabel.text = kind.hint
        inputTextView.accessibilityLabel = kind.hint
        hintLabel.isHidden = !inputTextView.text.isEmpty
    }

    func textViewDidChange(_ textView: UITextView) {
        updateHint()
    }

    func textView(_ textView: UITextView, shouldChangeTextIn range: NSRange, replacementText text: String) -> Bool {
        if text == "\n" {
            textView.resignFirstResponder()
            return false
        }
        return true
    }

    @IBAction func didPressImportWallet(_ sender: Any) {
        let secret = inputTextView.text ?? ""
        do {
            switch kind {
            case .phrase: try WalletService.shared.importWallet(phrase: secret)
            case .privateKey: try WalletService.shared.importWallet(privateKey: secret)
            }
        } catch {
            showMessage("Wallet not imported", error.localizedDescription)
            return
        }
        inputTextView.text = ""
        onImport?()
    }

    @IBAction func didPressNeverMind(_ sender: Any) {
        dismiss(animated: true, completion: nil)
    }
}
