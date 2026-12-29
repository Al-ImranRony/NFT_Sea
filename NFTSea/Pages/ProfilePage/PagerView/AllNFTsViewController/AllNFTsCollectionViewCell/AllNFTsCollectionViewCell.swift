//
//  AllNFTsCollectionViewCell.swift
//  NFTSea
//

import UIKit

class AllNFTsCollectionViewCell: UICollectionViewCell {

    @IBOutlet weak var nftImageView: UIImageView!
    @IBOutlet weak var nftNameLabel: UILabel!

    static let identifier = "AllNFTsCollectionViewCell"

    private let art = CAGradientLayer()
    private var imageLoad: Task<Void, Never>?

    static func nib() -> UINib {
        return UINib(nibName: "AllNFTsCollectionViewCell", bundle: nil)
    }

    override func awakeFromNib() {
        super.awakeFromNib()
        nftImageView.layer.cornerRadius = 10
        nftImageView.clipsToBounds = true
        nftImageView.contentMode = .scaleAspectFill
        art.startPoint = .zero
        art.endPoint = CGPoint(x: 1, y: 1)
        nftImageView.layer.insertSublayer(art, at: 0)
        nftNameLabel.textColor = .white
        isAccessibilityElement = true
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        art.frame = nftImageView.bounds
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        imageLoad?.cancel()
        nftImageView.image = nil
        art.isHidden = false
    }

    func configure(with nft: NFT) {
        nftNameLabel.text = nft.title
        accessibilityLabel = nft.title
        // Tokens without an image get colors picked from their number.
        let hue = CGFloat((nft.id &* 47) % 360) / 360
        art.colors = [
            UIColor(hue: hue, saturation: 0.65, brightness: 0.95, alpha: 1).cgColor,
            UIColor(hue: (hue + 0.22).truncatingRemainder(dividingBy: 1), saturation: 0.8, brightness: 0.55, alpha: 1).cgColor,
        ]
        guard let url = nft.imageURL else { return }
        imageLoad = Task { [weak self] in
            guard let data = try? await URLSession.shared.data(from: url).0,
                  let image = await UIImage(data: data)?.byPreparingThumbnail(ofSize: CGSize(width: 500, height: 500)),
                  !Task.isCancelled else { return }
            await self?.show(image)
        }
    }

    @MainActor
    private func show(_ image: UIImage) {
        nftImageView.image = image
        art.isHidden = true
    }
}
