//
//  WalletConnectTableViewCell.swift
//  NFTSea
//
//  Created by Bitmorpher 4 on 6/16/22.
//

import UIKit

class WalletConnectTableViewCell: UITableViewCell {
    
    private var onPress: (() -> Void)?
    
    @IBOutlet weak var wcButtonImageView: UIImageView!
    @IBOutlet weak var wcButtonLabel: UILabel!
    @IBOutlet weak var walletConnectButton: UIButton!
    
    static let identifier = "WalletConnectTableViewCell"
    
    static func nib() -> UINib {
        return UINib(nibName: "WalletConnectTableViewCell", bundle: nil)
    }

    override func awakeFromNib() {
        super.awakeFromNib()
        setupButton()
    }

    func setupButton () {
        walletConnectButton.layer.cornerRadius = 27
        walletConnectButton.setTitle("", for: .normal)
        walletConnectButton.layer.borderWidth = 0.5
        walletConnectButton.layer.borderColor = UIColor.white.cgColor
        walletConnectButton.layer.cornerRadius = 27
        self.selectionStyle = .none
    }
    
    func configure(title: String, symbol: String, onPress: @escaping () -> Void) {
        wcButtonImageView.image = UIImage(systemName: symbol)
        wcButtonImageView.tintColor = .white
        wcButtonImageView.contentMode = .scaleAspectFit
        wcButtonLabel.text = title
        wcButtonLabel.isAccessibilityElement = false
        walletConnectButton.accessibilityLabel = title
        self.onPress = onPress
    }

    @IBAction func didPressCWButton(_ sender: Any) {
        onPress?()
    }
}

