//
//  ProfilePagerViewController.swift
//  NFTSea
//
//  Created by Bitmorpher 4 on 6/21/22.
//

import UIKit
import Pageboy
import Pageboy
import Tabman

class PagerViewController: TabmanViewController{
    
    private let pages: [(title: String, viewController: UIViewController)] = [
        ("My NFTs", AllNFTsViewController(source: .owned)),
        ("Latest mints", AllNFTsViewController(source: .latest)),
    ]
    
    override func viewDidLoad() {
        super.viewDidLoad()
                
        self.dataSource = self
        
        setupPageBar()
    }
    
    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        
    }
    
    func setupPageBar() {
        let pageBar = TMBar.ButtonBar()
        pageBar.indicator.weight = .light
        pageBar.layout.contentInset = UIEdgeInsets(top: 0, left: 20.0, bottom: 0, right: 20.0)
        pageBar.buttons.customize { button in
            button.tintColor = UIColor(red: 183/255, green: 181/255, blue: 181/255, alpha: 1.0)
            button.selectedTintColor = .white
        }
        let systemBar = pageBar.systemBar()
        systemBar.backgroundStyle = .clear
        addBar(systemBar, dataSource: self, at:.top)
    }
}

extension PagerViewController: PageboyViewControllerDataSource, TMBarDataSource {
  
    func numberOfViewControllers(in pageboyViewController: PageboyViewController) -> Int {
        return pages.count
    }
    
    func viewController(for pageboyViewController: PageboyViewController, at index: PageboyViewController.PageIndex) -> UIViewController? {
        return pages[index].viewController
    }
    
    func defaultPage(for pageboyViewController: PageboyViewController) -> PageboyViewController.Page? {
        return nil
    }
    
    func barItem(for bar: TMBar, at index: Int) -> TMBarItemable {
        return TMBarItem(title: pages[index].title)
    }
}
