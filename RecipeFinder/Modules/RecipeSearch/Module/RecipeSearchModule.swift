import UIKit

/// Creates the search screen and connects its VIPER parts.
enum RecipeSearchModule {
    static func build(dependencies: AppDependencies) -> UIViewController {
        let interactor = RecipeSearchInteractor(service: dependencies.recipeService,
                                                history: dependencies.searchHistory)
        let wireframe = RecipeSearchWireframe(imageLoader: dependencies.imageLoader)
        let presenter = RecipeSearchPresenter(interactor: interactor, wireframe: wireframe)
        let viewController = RecipeSearchViewController(presenter: presenter, imageLoader: dependencies.imageLoader)
        presenter.view = viewController
        wireframe.viewController = viewController
        return UINavigationController(rootViewController: viewController)
    }
}
