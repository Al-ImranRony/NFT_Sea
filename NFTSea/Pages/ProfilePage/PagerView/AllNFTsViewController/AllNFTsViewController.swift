//
//  AllNFTsViewController.swift
//  NFTSea
//

import UIKit

extension Notification.Name {
    /// Posted after a mint is confirmed, so grids already on screen refresh.
    static let nftMinted = Notification.Name("NFTSea.nftMinted")
}

/// A grid of NFTs, either the wallet's own or the newest in the collection.
class AllNFTsViewController: UIViewController, UICollectionViewDelegateFlowLayout {

    enum Source {
        case owned, latest

        var emptyMessage: String {
            switch self {
            case .owned: return "You have no NFTs yet. Tap the center button to create your first one."
            case .latest: return "Nobody has minted an NFT here yet."
            }
        }
    }

    @IBOutlet weak var allNFTsCollectionView: UICollectionView!

    private let source: Source
    private let contract: NFTSeaContract
    private var tokens: [NFT] = []
    private var loading: Task<Void, Never>?
    private let messageLabel = Theme.label("", size: 16, color: Theme.secondaryText)

    init(source: Source, contract: NFTSeaContract = NFTSeaContract()) {
        self.source = source
        self.contract = contract
        super.init(nibName: "AllNFTsViewController", bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    deinit {
        loading?.cancel()
    }

    override func viewDidLoad() {
        super.viewDidLoad()

        allNFTsCollectionView.register(AllNFTsCollectionViewCell.nib(), forCellWithReuseIdentifier: AllNFTsCollectionViewCell.identifier)
        allNFTsCollectionView.delegate = self
        allNFTsCollectionView.dataSource = self
        allNFTsCollectionView.alwaysBounceVertical = true

        let refresh = UIRefreshControl()
        refresh.tintColor = .white
        refresh.addTarget(self, action: #selector(reload), for: .valueChanged)
        allNFTsCollectionView.refreshControl = refresh

        NotificationCenter.default.addObserver(self, selector: #selector(reload), name: .nftMinted, object: nil)

        messageLabel.textAlignment = .center
        messageLabel.accessibilityIdentifier = "gridMessage"
        messageLabel.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(messageLabel)
        NSLayoutConstraint.activate([
            messageLabel.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 60),
            messageLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 32),
            messageLabel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -32),
        ])
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        reload()
    }

    @objc private func reload() {
        loading?.cancel()
        if tokens.isEmpty { messageLabel.text = "Loading…" }
        loading = Task { [weak self, source, contract] in
            let result: Result<[NFT], Error>
            do {
                switch source {
                case .owned:
                    guard let address = WalletService.shared.address else { throw WalletError.noWallet }
                    result = .success(try await contract.tokens(ownedBy: address))
                case .latest:
                    result = .success(try await contract.latestTokens())
                }
            } catch {
                result = .failure(error)
            }
            guard !Task.isCancelled else { return }
            await self?.show(result)
        }
    }

    @MainActor
    private func show(_ result: Result<[NFT], Error>) {
        allNFTsCollectionView.refreshControl?.endRefreshing()
        switch result {
        case .success(let newTokens):
            tokens = newTokens
            messageLabel.text = newTokens.isEmpty ? source.emptyMessage : nil
            allNFTsCollectionView.reloadData()
        case .failure(let error):
            // Keep showing what was loaded before when a refresh fails.
            messageLabel.text = tokens.isEmpty ? error.localizedDescription : nil
        }
    }

    func collectionView(_ collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout, sizeForItemAt indexPath: IndexPath) -> CGSize {
        return CGSize(width: 165, height: 175)
    }

    func collectionView(_ collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout, insetForSectionAt section: Int) -> UIEdgeInsets {
        return UIEdgeInsets(top: 20, left: 20, bottom: 110, right: 20)
    }
}

extension AllNFTsViewController: UICollectionViewDataSource {

    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        tokens.count
    }

    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let cell = collectionView.dequeueReusableCell(withReuseIdentifier: AllNFTsCollectionViewCell.identifier, for: indexPath) as! AllNFTsCollectionViewCell
        cell.configure(with: tokens[indexPath.item])
        return cell
    }
}
