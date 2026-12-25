import UIKit

protocol RecipeSearchWireframeProtocol {
    func showDetails(of recipe: Recipe)
}

final class RecipeSearchWireframe: RecipeSearchWireframeProtocol {
    weak var viewController: UIViewController?

    private let imageLoader: ImageLoaderProtocol

    init(imageLoader: ImageLoaderProtocol) {
        self.imageLoader = imageLoader
    }

    func showDetails(of recipe: Recipe) {
        let details = RecipeDetailsModule.build(recipe: recipe, imageLoader: imageLoader)
        viewController?.navigationController?.pushViewController(details, animated: true)
    }
}
