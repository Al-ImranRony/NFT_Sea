//
//  SplashViewController.swift
//  NFTing
//
//  Created by iRny - Bitmorpher 4 on 6/1/22.
//

import UIKit
import AVKit
import AVFoundation


class SplashViewController: UIViewController {
    
    var alreadySplashShowed = false
    
    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        playVideo()
    }

    
    private func playVideo() {
        guard let path = Bundle.main.path(forResource: "splashVideo", ofType: "mp4") else {
            goToLoginOrHomePage()
            return
        }

        let player = AVPlayer(url: URL(fileURLWithPath: path))
        let playerLayer = AVPlayerLayer(player: player)
        playerLayer.frame = self.view.bounds
        playerLayer.videoGravity = .resizeAspectFill
        self.view.layer.addSublayer(playerLayer)

        for name in [NSNotification.Name.AVPlayerItemDidPlayToEndTime, .AVPlayerItemFailedToPlayToEndTime] {
            NotificationCenter.default.addObserver(self, selector: #selector(goToLoginOrHomePage), name: name, object: player.currentItem)
        }
        player.play()
    }

    @objc private func goToLoginOrHomePage() {
        if alreadySplashShowed {
            return
        }
        alreadySplashShowed = true

        if WalletService.shared.address != nil {
            SceneDelegate.show(HomeTabBarViewController(), from: view)
        } else {
            SceneDelegate.show(storyBoard.instantiateViewController(withIdentifier: "loginVC"), from: view)
        }
    }
}
