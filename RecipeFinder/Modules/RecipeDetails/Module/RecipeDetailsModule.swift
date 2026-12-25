import UIKit

/// Creates the details screen and connects its VIPER parts.
/// It has no interactor, because the recipe arrives complete from the search screen.
enum RecipeDetailsModule {
    static func build(recipe: Recipe, imageLoader: ImageLoaderProtocol) -> UIViewController {
        let wireframe = RecipeDetailsWireframe()
        let presenter = RecipeDetailsPresenter(recipe: recipe, wireframe: wireframe)
        let viewController = RecipeDetailsViewController(presenter: presenter, imageLoader: imageLoader)
        presenter.view = viewController
        wireframe.viewController = viewController
        return viewController
    }
}
