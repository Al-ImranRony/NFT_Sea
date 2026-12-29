//
//  HomeViewController.swift
//  NFTSea
//
//  Created by Bitmorpher 4 on 6/5/22.
//

import UIKit

struct Model  {
    let itemName: String
    let itemImageName: String
    let categoryName: String
    let priceTag: String
    
    init(itemName: String, itemImageName: String, categoryName: String, priceTag: String) {
        self.itemName = itemName
        self.itemImageName = itemImageName
        self.categoryName = categoryName
        self.priceTag = priceTag
    }
}

class HomeViewController: UIViewController {
    
    @IBOutlet weak var menuButton: UIButton!
    @IBOutlet weak var titleLabel: UILabel!
    @IBOutlet weak var searchBar: UISearchBar!
    
    @IBOutlet var table: UITableView!
    var assetModel = [Model]()
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        showPreviewNote()
        
        //TableView
        table.register(AssetTableViewCell.nib(), forCellReuseIdentifier: AssetTableViewCell.identifier)
        table.register(TrendingTableViewCell.nib(), forCellReuseIdentifier: TrendingTableViewCell.identifier)
        table.register(NewItemTableViewCell.nib(), forCellReuseIdentifier: NewItemTableViewCell.identifier)
        table.dataSource = self
        table.delegate =  self
        
        table.separatorStyle = .none
        table.backgroundColor = UIColor(red: 31/255, green: 27/255, blue: 49/255, alpha: 1.0)
        
        modelInit()
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        table.reloadData()
    }
    
    /// Sample content that previews the marketplace design. Real tokens are in the NFTs and Latest tabs.
    private func modelInit() {
        assetModel = [("Wildflowers", "asset1"), ("Berries", "asset2"), ("Eggs", "asset3"), ("Apple", "asset4")].map {
            Model(itemName: $0.0, itemImageName: $0.1, categoryName: "Sample", priceTag: "Sample")
        }
    }

    
    @IBAction func menuButtonPressed(_ sender: Any) {}

    /// Search and the menu belong to the marketplace, which isn't built yet, so a note takes their place.
    private func showPreviewNote() {
        menuButton.isHidden = true
        searchBar.isHidden = true
        let note = Theme.label("A design preview with sample items. Real NFTs are in the NFTs and Latest tabs.", size: 14, color: Theme.secondaryText)
        note.textAlignment = .center
        note.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(note)
        NSLayoutConstraint.activate([
            note.centerYAnchor.constraint(equalTo: searchBar.centerYAnchor),
            note.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 32),
            note.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -32),
        ])
    }
}

extension HomeViewController: UITableViewDelegate, UITableViewDataSource {
    //TODO: accordance to row...
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return 1
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        
        if (indexPath.section == 0) {
            let tableCell = table.dequeueReusableCell(withIdentifier: AssetTableViewCell.identifier, for: indexPath) as! AssetTableViewCell
            tableCell.configure(with: assetModel)
            tableCell.selectionStyle = .none
            return tableCell
            
        } else if (indexPath.section == 1) {
            let tableCell = table.dequeueReusableCell(withIdentifier: TrendingTableViewCell.identifier, for: indexPath) as! TrendingTableViewCell
            tableCell.configure(with: assetModel)
            tableCell.selectionStyle = .none
            return tableCell
            
        } else {
            let tableCell = table.dequeueReusableCell(withIdentifier: NewItemTableViewCell.identifier, for: indexPath) as! NewItemTableViewCell
            tableCell.selectionStyle = .none
            tableCell.configure(with: assetModel)
            return tableCell
        }
    }
    
    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        if (indexPath.section == 0) {
            return 180.0  //20(top)+ 110(img) + 8(padding) + 12(label) + 30(Bottom)
        } else if (indexPath.section == 1) {
            return 200.0
        } else {
            return 272.0
        }
    }
    
    func tableView(_ tableView: UITableView, willDisplay cell: UITableViewCell, forRowAt indexPath: IndexPath) {
        cell.backgroundColor = .clear
    }
    
    func numberOfSections(in tableView: UITableView) -> Int {
        3
    }
    
    func tableView(_ tableView: UITableView, willSelectRowAt indexPath: IndexPath) -> IndexPath? {
        if (indexPath.section == 0) {
            return nil
        }
        return indexPath
    }
}
