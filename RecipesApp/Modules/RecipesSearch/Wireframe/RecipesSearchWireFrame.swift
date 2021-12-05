//
//  RecipesSearchWireFrame.swift
//  RecipesApp
//
//  Created by Muhammad Hassan Nawar on 12/4/21.
//

import UIKit

protocol SearchWireFrameProtocol {
    func showRecipeDetails(recipe: Recipe)
}

// MARK: - Search wireFrame Protocol method to navigate to recipe details
class SearchWireFrame: SearchWireFrameProtocol {
    var parentNavigationController: UINavigationController?
    func showRecipeDetails(recipe: Recipe) {
        RecipeDetailsWireFrame().showRecipeDetailsScreen(in: parentNavigationController, recipe: recipe)
    }
}
