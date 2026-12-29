//
//  AppDelegate.swift
//  NFTSea
//
//  Created by Bitmorpher 4 on 6/5/22.
//

import FirebaseCore
import UIKit

public let storyBoard = UIStoryboard(name: "Main", bundle: nil)

@main
class AppDelegate: UIResponder, UIApplicationDelegate {

    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        FirebaseApp.configure()
        WalletService.eraseLegacySecrets()

        #if DEBUG
        // UI tests start from a clean device.
        if ProcessInfo.processInfo.arguments.contains("-resetWallet") {
            try? WalletService.shared.removeWallet()
            ProfileStore.shared.reset()
        }
        #endif
        return true
    }
}
