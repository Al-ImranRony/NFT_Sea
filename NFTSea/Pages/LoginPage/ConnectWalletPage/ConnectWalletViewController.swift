//
//  ConnectWalletViewController.swift
//  NFTSea
//

import UIKit

class ConnectWalletViewController: UIViewController, UITableViewDelegate, UITableViewDataSource {

    private enum Row {
        case create, divider, importPhrase, importKey

        var title: String {
            switch self {
            case .create: return "Create a new wallet"
            case .divider: return ""
            case .importPhrase: return "Import recovery phrase"
            case .importKey: return "Import private key"
            }
        }

        var symbol: String {
            switch self {
            case .create: return "plus.circle"
            case .divider: return ""
            case .importPhrase: return "text.justify"
            case .importKey: return "key"
            }
        }
    }

    @IBOutlet weak var topLabel: UILabel!
    @IBOutlet weak var cwTableView: UITableView!

    private let rows: [Row] = [.create, .divider, .importPhrase, .importKey]

    override func viewDidLoad() {
        super.viewDidLoad()

        topLabel.text = "NFT Sea runs on the \(ChainConfig.current.name) test network. Don't import a wallet that holds real funds."
        topLabel.textColor = .white
        topLabel.font = Theme.font(16, bold: true)
        topLabel.numberOfLines = 0

        cwTableView.register(WalletConnectTableViewCell.nib(), forCellReuseIdentifier: WalletConnectTableViewCell.identifier)
        cwTableView.register(DividOrTableViewCell.nib(), forCellReuseIdentifier: DividOrTableViewCell.identifier)
        cwTableView.delegate = self
        cwTableView.dataSource = self
        cwTableView.separatorStyle = .none
    }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        rows.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let row = rows[indexPath.row]
        if row == .divider {
            let cell = tableView.dequeueReusableCell(withIdentifier: DividOrTableViewCell.identifier, for: indexPath)
            cell.selectionStyle = .none
            return cell
        }
        let cell = tableView.dequeueReusableCell(withIdentifier: WalletConnectTableViewCell.identifier, for: indexPath) as! WalletConnectTableViewCell
        cell.configure(title: row.title, symbol: row.symbol) { [weak self] in self?.select(row) }
        return cell
    }

    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        return 74
    }

    private func select(_ row: Row) {
        switch row {
        case .create: createWallet()
        case .importPhrase: showImport(.phrase)
        case .importKey: showImport(.privateKey)
        case .divider: break
        }
    }

    private func createWallet() {
        do {
            let phrase = try WalletService.shared.createWallet()
            let phraseVC = RecoveryPhraseViewController(phrase: phrase) { [weak self] in
                SceneDelegate.show(HomeTabBarViewController(), from: self?.view)
            }
            present(phraseVC, animated: true)
        } catch {
            showMessage("Wallet not created", error.localizedDescription)
        }
    }

    private func showImport(_ kind: InputModalViewController.Kind) {
        let importVC = storyBoard.instantiateViewController(withIdentifier: "InputModalViewController") as! InputModalViewController
        importVC.kind = kind
        importVC.onImport = { [weak self] in
            SceneDelegate.show(HomeTabBarViewController(), from: self?.view)
        }
        present(importVC, animated: true)
    }
}
