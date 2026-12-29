//
//  CreateNFTViewController.swift
//  NFTSea
//

import UIKit

/// Mints an NFT whose name, description and image link are stored on chain.
class CreateNFTViewController: UIViewController {

    private let contract: NFTSeaContract
    private let onMint: () -> Void
    private let nameField = CreateNFTViewController.field("Name", identifier: "nftName")
    private let descriptionField = CreateNFTViewController.field("Description (optional)", identifier: "nftDescription")
    private let imageField = CreateNFTViewController.field("Image link, https (optional)", identifier: "nftImage")
    private let mintButton = Theme.button("Mint")
    private let statusLabel = Theme.label("", size: 15, color: Theme.secondaryText)

    init(contract: NFTSeaContract = NFTSeaContract(), onMint: @escaping () -> Void = {}) {
        self.contract = contract
        self.onMint = onMint
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = Theme.background
        title = "Create NFT"
        navigationItem.leftBarButtonItem = UIBarButtonItem(barButtonSystemItem: .close, target: self, action: #selector(closePressed))

        imageField.keyboardType = .URL
        imageField.autocapitalizationType = .none
        imageField.autocorrectionType = .no
        mintButton.addTarget(self, action: #selector(mintPressed), for: .touchUpInside)
        mintButton.accessibilityIdentifier = "mintButton"
        statusLabel.accessibilityIdentifier = "mintStatus"

        let stack = UIStackView(arrangedSubviews: [
            Theme.label("Mint on \(contract.config.name). Everything you enter is public and can't be changed later.", size: 16, color: Theme.secondaryText),
            nameField, descriptionField, imageField, mintButton, statusLabel,
        ])
        stack.axis = .vertical
        stack.spacing = 16
        view.addScrollingStack(stack)
    }

    @objc private func closePressed() {
        dismiss(animated: true)
    }

    @objc private func mintPressed() {
        guard let metadata = enteredMetadata() else { return }
        view.endEditing(true)
        // One mint at a time: the button stays off until this one has finished.
        setBusy("Preparing…")
        Task { await quote(metadata) }
    }

    private func enteredMetadata() -> NFTMetadata? {
        func text(_ field: UITextField) -> String? {
            let value = field.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            return value.isEmpty ? nil : value
        }
        guard let name = text(nameField) else {
            showMessage("Name needed", "Give your NFT a name first.")
            return nil
        }
        let image = text(imageField)
        if let image = image, URL(string: image)?.scheme?.lowercased() != "https" {
            showMessage("Check the image link", "It should start with https://")
            return nil
        }
        return NFTMetadata(name: name, description: text(descriptionField), image: image)
    }

    @MainActor
    private func quote(_ metadata: NFTMetadata) async {
        do {
            guard let address = WalletService.shared.address else { throw WalletError.noWallet }
            let quote = try await contract.quoteMint(uri: metadata.tokenURI(), from: address)
            askToConfirm(quote, name: metadata.name)
        } catch {
            fail(error)
        }
    }

    private func askToConfirm(_ quote: MintQuote, name: String) {
        let alert = UIAlertController(
            title: "Mint “\(name)”?",
            message: "This costs up to \(quote.maxCost.etherString(decimals: 8)) on \(contract.config.name).",
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel) { [weak self] _ in self?.setIdle("") })
        alert.addAction(UIAlertAction(title: "Mint", style: .default) { [weak self] _ in
            Task { await self?.mint(quote) }
        })
        present(alert, animated: true)
    }

    @MainActor
    private func mint(_ quote: MintQuote) async {
        guard await UserPresence.confirm(reason: "Sign the transaction that mints your NFT") else {
            setIdle("Not minted.")
            return
        }
        do {
            setBusy("Sending…")
            let hash = try await contract.send(quote, signedBy: .shared)
            setBusy("Waiting for the network to confirm…")
            try await contract.waitForMint(hash)
            NotificationCenter.default.post(name: .nftMinted, object: nil)
            onMint()
            setIdle("Minted.")
            showMessage("NFT minted", "It's now in your NFTs tab.") { [weak self] in self?.dismiss(animated: true) }
        } catch {
            fail(error)
        }
    }

    private func fail(_ error: Error) {
        setIdle(error.localizedDescription)
        UIAccessibility.post(notification: .announcement, argument: error.localizedDescription)
    }

    private func setBusy(_ status: String) {
        mintButton.isEnabled = false
        isModalInPresentation = true
        navigationItem.leftBarButtonItem?.isEnabled = false
        statusLabel.text = status
    }

    private func setIdle(_ status: String) {
        mintButton.isEnabled = true
        isModalInPresentation = false
        navigationItem.leftBarButtonItem?.isEnabled = true
        statusLabel.text = status
    }

    private static func field(_ placeholder: String, identifier: String) -> UITextField {
        let field = UITextField()
        field.attributedPlaceholder = NSAttributedString(string: placeholder, attributes: [.foregroundColor: Theme.secondaryText])
        field.accessibilityLabel = placeholder
        field.accessibilityIdentifier = identifier
        field.font = Theme.font(17)
        field.adjustsFontForContentSizeCategory = true
        field.textColor = .white
        field.backgroundColor = Theme.field
        field.layer.cornerRadius = 10
        field.leftView = UIView(frame: CGRect(x: 0, y: 0, width: 14, height: 1))
        field.leftViewMode = .always
        field.heightAnchor.constraint(greaterThanOrEqualToConstant: 50).isActive = true
        return field
    }
}
