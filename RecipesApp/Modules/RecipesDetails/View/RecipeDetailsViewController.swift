//
//  RecipeDetailsViewController.swift
//  RecipesApp
//
//  Created by Muhammad Hassan Nawar on 12/6/21.
//

import UIKit
import SDWebImage

protocol RecipeDetailsView: AnyObject {
}

class RecipeDetailsViewController: UIViewController {
    // MARK: - Properties And Outlets
    var presenter: RecipeDetailsPresenter?
    @IBOutlet weak var recipeImageView: UIImageView!
    @IBOutlet weak var recipeTitleLabel: UILabel!
    @IBOutlet weak var recipeIngredientsLabel: UILabel!
    
    // MARK: - Lifecycle Methods
    override func viewDidLoad() {
        super.viewDidLoad()
        self.title = "Recipe Details"
        addShareButtonInNavigationBar()
    }
    
    func addShareButtonInNavigationBar() {
        let doneButton = UIBarButtonItem(image: #imageLiteral(resourceName: "share"),
                                         style: UIBarButtonItem.Style.plain,
                                         target: self, action: #selector(self.clickOnShareRecipe(sender:)))
        self.navigationItem.rightBarButtonItem = doneButton
        
    }
    
    @objc func clickOnShareRecipe(sender: UIBarButtonItem) {
        print("share")
    }
    
    @IBAction func recipeWebsite(_ sender: Any) {
    }
}

// MARK: - View Protocol
extension RecipeDetailsViewController: RecipeDetailsView {
}
