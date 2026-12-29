//
//  ProfileViewController.swift
//  NFTSea
//
//  Created by Bitmorpher 4 on 6/19/22.
//

import UIKit
import Pageboy


class ProfileViewController: UIViewController {
    private var profileImageView = UIImageView()
    private var dpEditButton = UIButton()
    
    @IBOutlet weak var profileNameLabel: UILabel!
    @IBOutlet weak var publicAddressButton: UIButton!
    
    private let balanceLabel = Theme.label("", size: 15, bold: true)

    @IBOutlet weak var pagerViewHeightConstraint: NSLayoutConstraint!
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        setupProfileImageView()
        setupDPEditButton()
        setupProfileNameLabel()
        setupPublicAddressButton()
        setupBalanceAndMenu()
        
        getPagerViewHeight()
    }
    
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        loadBalance()
    }

    private func setupProfileImageView() {
        let imageViewSize = getProfileImageViewSize()
        let imageViewWidth = imageViewSize.width
        let imageViewHeight = imageViewSize.height
        profileImageView = UIImageView(frame: CGRect(x: 0, y: 0, width: imageViewWidth, height: imageViewHeight))
        setProfileImageViewFrame()
        self.view.addSubview(profileImageView)
        profileImageView.layer.masksToBounds = true
        profileImageView.layer.cornerRadius = profileImageView.frame.size.width / 2
        profileImageView.layer.borderColor = UIColor(red: 68/255, green: 75/255, blue: 229/255, alpha: 1.0).cgColor
        profileImageView.layer.borderWidth = 2
        profileImageView.image = getProfileImage()
    }
    
    private func getProfileImage() -> UIImage {
        let image = UIImage(named: "asset1")
        return image!
    }
    
    private func getProfileImageViewSize() -> CGSize {
        return CGSize(width: 120, height: 120)
    }
    
    private func setProfileImageViewFrame() {
        var viewFrame = profileImageView.frame
        viewFrame.origin.y = 0 + getProfileImageViewFlotedPartHeight()
        viewFrame.origin.x = (self.view.bounds.width / 2) - (profileImageView.frame.width / 2)
        profileImageView.frame = viewFrame
    }
    
    private func getProfileImageViewFlotedPartHeight() ->  CGFloat {
        return 110
    }
    
    private func setupDPEditButton() {
        let editButtonSize = getEditButtonSize()
        dpEditButton = UIButton(frame: CGRect(x: 0, y: 0, width: editButtonSize.width, height: editButtonSize.height))
        setEditButtonFrame()
        self.view.addSubview(dpEditButton)
        dpEditButton.layer.masksToBounds = true
        dpEditButton.layer.cornerRadius = dpEditButton.frame.size.width / 2
        dpEditButton.setImage(UIImage(named: "dpEditIcon"), for: .normal)
        dpEditButton.addTarget(self, action: #selector(editButtonAction(sender:)), for: .touchUpInside)
    }
    
    @objc private func editButtonAction(sender: UIButton){
        editName()
    }
    
    private func getEditButtonSize() -> CGSize {
        return CGSize(width: 24, height: 24)
    }
    
    private func setEditButtonFrame() {
        var editButtonFrame = dpEditButton.frame
        editButtonFrame.origin.y = profileImageView.frame.height + profileImageView.bounds.size.height - getEditButtonFlotedPartHeight()
        editButtonFrame.origin.x = profileImageView.frame.width + profileImageView.bounds.size.width
        dpEditButton.frame = editButtonFrame
    }
    
    private func getEditButtonFlotedPartHeight() ->  CGFloat {
        return 40
    }
    
    private func setupProfileNameLabel() {
        profileNameLabel.text = ProfileStore.shared.displayName
        profileNameLabel.textColor = .white
        profileNameLabel.font = UIFont(name: "SourceSansPro-SemiBold", size: 24)
    }
    
    private func setupPublicAddressButton() {
        publicAddressButton.setTitle(WalletService.shared.address.map(Self.shortened), for: .normal)
        publicAddressButton.accessibilityLabel = "Copy wallet address"
        publicAddressButton.accessibilityIdentifier = "copyAddress"
        publicAddressButton.backgroundColor = UIColor(red: 255/255, green: 255/255, blue: 255/255, alpha: 0.1)
        publicAddressButton.layer.cornerRadius = 15
    }

    /// 0x1234…abcd: enough to recognise an address by.
    static func shortened(_ address: String) -> String {
        address.count > 12 ? "\(address.prefix(6))…\(address.suffix(4))" : address
    }

    @IBAction func didPressPubKeyButton(_ sender: Any) {
        guard let address = WalletService.shared.address else { return }
        UIPasteboard.general.string = address
        showMessage("Address copied", address)
    }

    private func setupBalanceAndMenu() {
        balanceLabel.textAlignment = .right
        balanceLabel.accessibilityIdentifier = "balance"
        let menuButton = UIButton(type: .system)
        menuButton.setImage(UIImage(systemName: "ellipsis.circle"), for: .normal)
        menuButton.tintColor = .white
        menuButton.accessibilityLabel = "Wallet options"
        menuButton.showsMenuAsPrimaryAction = true
        menuButton.menu = UIMenu(children: [
            UIAction(title: "Edit name", image: UIImage(systemName: "pencil")) { [weak self] _ in self?.editName() },
            UIAction(title: "Remove wallet", image: UIImage(systemName: "trash"), attributes: .destructive) { [weak self] _ in self?.confirmRemoval() },
        ])
        let row = UIStackView(arrangedSubviews: [balanceLabel, menuButton])
        row.spacing = 10
        row.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(row)
        NSLayoutConstraint.activate([
            row.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 8),
            row.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20),
            menuButton.widthAnchor.constraint(equalToConstant: 44),
            menuButton.heightAnchor.constraint(equalToConstant: 44),
        ])
    }

    private func loadBalance() {
        guard let address = WalletService.shared.address else { return }
        let config = ChainConfig.current
        Task { [weak self] in
            let balance = try? await EthereumRPC(url: config.rpcURL).balance(of: address)
            await MainActor.run { self?.balanceLabel.text = balance?.etherString() ?? "Balance unavailable" }
        }
    }

    private func editName() {
        let alert = UIAlertController(title: "Display name", message: nil, preferredStyle: .alert)
        alert.addTextField { $0.placeholder = "Name" }
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        alert.addAction(UIAlertAction(title: "Save", style: .default) { [weak self, weak alert] _ in
            let name = alert?.textFields?.first?.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            guard !name.isEmpty, let address = WalletService.shared.address else { return }
            ProfileStore.shared.save(name: name, for: address)
            self?.profileNameLabel.text = name
        })
        present(alert, animated: true)
    }

    private func confirmRemoval() {
        let alert = UIAlertController(title: "Remove this wallet?", message: "Without your recovery phrase or private key you can't get it back.", preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        alert.addAction(UIAlertAction(title: "Remove", style: .destructive) { [weak self] _ in
            do {
                try WalletService.shared.removeWallet()
                ProfileStore.shared.reset()
                SceneDelegate.show(storyBoard.instantiateViewController(withIdentifier: "loginVC"), from: self?.view)
            } catch {
                self?.showMessage("Wallet not removed", error.localizedDescription)
            }
        })
        present(alert, animated: true)
    }

    func getPagerViewHeight() {
        if (DeviceHandler.isIpad()) {
            pagerViewHeightConstraint.constant = 500
        } else if (!DeviceHandler.isNotchedDevice()) {
            pagerViewHeightConstraint.constant = 410
        } else {
            pagerViewHeightConstraint.constant = 455
        }
    }
}
