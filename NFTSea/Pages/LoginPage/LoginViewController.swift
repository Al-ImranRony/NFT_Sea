//
//  LoginViewController.swift
//  NFTSea
//
//  Created by Bitmorpher 4 on 6/14/22.
//

import UIKit

class LoginViewController: UIViewController {
    
    @IBOutlet weak var connectWalletButton: UIButton!
    
    override func viewDidLoad() {

        super.viewDidLoad()

        connectWalletButton.setTitle("Get started", for: .normal)
        connectWalletButton.setTitleColor(.white, for: .normal)
        connectWalletButton.titleLabel?.font = Theme.font(17, bold: true)
        connectWalletButton.backgroundColor = Theme.accent
        connectWalletButton.layer.cornerRadius = 24
        
    }
    
    @IBAction func didPressConnectButton(_ sender: Any) {
        
        let storyboard = UIStoryboard(name: "Main", bundle: nil)
        let connectWalletVC = storyboard.instantiateViewController(withIdentifier: "connectWalletVC") as! ConnectWalletViewController
        navigationController?.present(connectWalletVC, animated: true, completion: nil)
    }
    
    
    
}
