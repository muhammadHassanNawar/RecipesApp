//
//  RecipeDetailsWireFrame.swift
//  RecipesApp
//
//  Created by Muhammad Hassan Nawar on 12/6/21.
//

import SafariServices
import UIKit

class RecipeDetailsWireFrame {
    var parentNavigationController: UINavigationController?
    func showRecipeDetailsScreen(in parentNavigationController: UINavigationController? = nil, recipe: Recipe) {
        guard let parentNavigationController = parentNavigationController ?? self.parentNavigationController,
              let controller = RecipeDetailsModule().configure(parentNavigationController: parentNavigationController, recipe: recipe) else { return }
        self.parentNavigationController = parentNavigationController
        self.parentNavigationController?.pushViewController(controller, animated: false)
    }
}
