//
//  HomeTabBarViewController.swift
//  NFTSea
//
//  Created by Bitmorpher 4 on 6/8/22.
//

import UIKit


//protocol HomeTabBarVCDelegate {
//    func homeTabBarCalled()
//}

class HomeTabBarViewController: UITabBarController {
    
    let customTab = CreateTabBar()
    let centerTabBar = CreateTabBar()
    
    var isAlreadyLoaded = false
    var isTabBarSizeUpdated = false
    
    
    private lazy var barBackgroundView = UIImageView(image: getTabBarBGImage())

    override func viewDidLoad() {
        super.viewDidLoad()
        
        configureTabBarItems()
        
        self.selectedIndex = 0
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        
        if isAlreadyLoaded { return }
        isAlreadyLoaded = true
        delegate = self
    }
    
    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        
        view.translatesAutoresizingMaskIntoConstraints = false
        
        tabBar.frame.size.height = 94
        tabBar.frame.origin.y = view.frame.height - tabBar.frame.size.height
        
        tabBar.isTranslucent = true
        
        
        UITabBar.appearance().barTintColor = UIColor.clear
        UITabBar.appearance().tintColor = UIColor(red: 122/255, green: 54/255, blue: 247/255, alpha: 1.0)

        let barBackground = UITabBarAppearance()
        barBackground.backgroundEffect = .none
        barBackground.shadowColor = .clear
        tabBar.standardAppearance = barBackground
        
//        UITabBar.appearance().unselectedItemTintColor = UIColor(red: 122/255, green: 54/255, blue: 247/255, alpha: 1)

        if barBackgroundView.superview == nil { tabBar.addSubview(barBackgroundView) }
        barBackgroundView.frame = tabBar.bounds
        tabBar.sendSubviewToBack(barBackgroundView)
        
        tabBar.itemPositioning = .fill
        tabBar.itemSpacing = UIScreen.main.bounds.width/6
    }
    
    //Multidevice catalogues
    func getTabBarBGImage() -> UIImage {
        let deviceTypeTab = DeviceHandler.isIpad()
        if deviceTypeTab {
            return UIImage(named: "tabBarBackground_tab")!
        }else {
            return UIImage(named: "tabBackground")!
        }
    }

    
    private func configureTabBarItems() {
        customTab.tabBarControllerDelegate = self
        self.setValue(customTab, forKey: "tabBar")
        var textAttributes  :  [NSAttributedString.Key : NSObject] = [:]
        let paragraphStyle = NSMutableParagraphStyle()
        paragraphStyle.lineHeightMultiple = 0.99
        if let font = UIFont(name: "Source Sans Pro", size: 14) {
            textAttributes = [
                NSAttributedString.Key.font : font,
                NSAttributedString.Key.kern : 0.1 as NSObject,
                NSAttributedString.Key.paragraphStyle : paragraphStyle,
            ]
        }
        customTab.backgroundColor = .clear
        
        let homeVC = storyBoard.instantiateViewController(withIdentifier: "home")
        let navHomeVC = UINavigationController(rootViewController: homeVC)
        navHomeVC.isNavigationBarHidden = true
//        navHomeVC.tabBarItem.imageInsets = getTabBarItemImageInsets()
        var customTabBarItem:UITabBarItem = UITabBarItem(title: "Home", image: UIImage(named: "homeTabIcon"), selectedImage: UIImage(named: "selectedHomeTabIcon"))
        navHomeVC.tabBarItem = customTabBarItem
        let selectedColor   = UIColor(red: 122/255, green: 54/255, blue: 247/255, alpha: 1.0)
        navHomeVC.tabBarItem.setTitleTextAttributes(textAttributes, for: .normal)
        navHomeVC.tabBarItem.image?.withRenderingMode(.alwaysOriginal)
        navHomeVC.tabBarItem.titlePositionAdjustment = getTextBottomSpace()
        
        let myNFTsVC = AllNFTsViewController(source: .owned)
        myNFTsVC.view.backgroundColor = Theme.background
        myNFTsVC.navigationItem.title = "My NFTs"
        let navMyNFTsVC = UINavigationController(rootViewController: myNFTsVC)
        navMyNFTsVC.tabBarItem.image = UIImage(named: "myNFTsTabIcon")
        //navThirdTabVC.tabBarItem.selectedImage = UIImage(named: "MyLogosTabIconSelected")
//        navMyNFTsVC.tabBarItem.imageInsets = getTabBarItemImageInsets()
        navMyNFTsVC.tabBarItem.title = "NFTs"
        navMyNFTsVC.tabBarItem.setTitleTextAttributes(textAttributes, for: .normal)
        navMyNFTsVC.tabBarItem.image?.withRenderingMode(.alwaysOriginal)
        navMyNFTsVC.tabBarItem.titlePositionAdjustment = getTextBottomSpace()
        
        // Holds the space under the floating Create button, which opens the Create screen instead.
        let navCreateNFTVC = UIViewController()
        navCreateNFTVC.tabBarItem.isEnabled = false
        
        let thirdTabVC = AllNFTsViewController(source: .latest)
        thirdTabVC.view.backgroundColor = Theme.background
        thirdTabVC.navigationItem.title = "Latest mints"
        let navThirdTabVC = UINavigationController(rootViewController: thirdTabVC)
        navThirdTabVC.tabBarItem.image = UIImage(named: "starIcon")
        //navThirdTabVC.tabBarItem.selectedImage = UIImage(named: "MyLogosTabIconSelected")
//        navThirdTabVC.tabBarItem.imageInsets = getTabBarItemImageInsets()
        navThirdTabVC.tabBarItem.title = "Latest"
//        navThirdTabVC.tabBarItem.imageInsets = getTabBarItemImageInsets()
        navThirdTabVC.tabBarItem.setTitleTextAttributes(textAttributes, for: .normal)
        navThirdTabVC.tabBarItem.titlePositionAdjustment = getTextBottomSpace()
        
        let profileVC = storyBoard.instantiateViewController(withIdentifier: "profileVC")
        let navProfileVC = UINavigationController(rootViewController: profileVC)
        navProfileVC.tabBarItem.title = "Profile"
        navProfileVC.tabBarItem.setTitleTextAttributes(textAttributes, for: .normal)
        navProfileVC.tabBarItem.image = UIImage(named: "profileTabIcon")
        navProfileVC.tabBarItem.titlePositionAdjustment = UIOffset(horizontal: -15, vertical: 15)
        navProfileVC.tabBarItem.imageInsets = UIEdgeInsets(top: 0, left: 15, bottom: 0, right: -15)
//        navProfileVC.tabBarItem.titlePositionAdjustment = getTextBottomSpace()
        navProfileVC.isNavigationBarHidden = true
        
        viewControllers = [navHomeVC, navMyNFTsVC, navCreateNFTVC, navThirdTabVC, navProfileVC]
//        tabBar.isTranslucent = false
        
    }
    
    private func getTabBarItemImageInsets()-> UIEdgeInsets {
        if (DeviceHandler.isIpad()) {
            return UIEdgeInsets(top: -2, left: 5, bottom: -2, right: 5)
        } else if (!DeviceHandler.isNotchedDevice()) {
            return UIEdgeInsets(top: -2, left: 0, bottom: -2, right: 0)
        } else {
            return UIEdgeInsets(top: -2, left: 0, bottom: -2, right: 0)
        }
    }
    
    private func getTabBarItemTitleInsets()-> UIOffset {
        return UIOffset(horizontal: 12, vertical: 12)
    }
    
    private func getTextBottomSpace() -> UIOffset {
        if (DeviceHandler.isIpad()) {
            return UIOffset(horizontal: 0, vertical: 5)
        } else if (!DeviceHandler.isNotchedDevice()) {
            return UIOffset(horizontal: 0, vertical: -20)
        } else {
            return UIOffset(horizontal: 0, vertical: -3)
        }
    }
}

extension HomeTabBarViewController : CreateNFTTabBarDelegate {
    func createButtonPressed() {
        let createNFTVC = CreateNFTViewController { [weak self] in self?.selectedIndex = 1 }
        let navCreateNFTVC = UINavigationController(rootViewController: createNFTVC)
        self.present(navCreateNFTVC, animated: true, completion: nil)
    }
}

extension HomeTabBarViewController: UITabBarControllerDelegate {
    func tabBarController(_ tabBarController: UITabBarController, shouldSelect viewController: UIViewController) -> Bool {
        return viewController.tabBarItem.isEnabled
    }
}
