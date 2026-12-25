import Foundation

struct RecipeDetailsViewModel: Equatable {
    let title: String
    let source: String
    let healthLabels: String
    let ingredients: String
    let imageURL: URL?
    let hasWebsite: Bool
    let canShare: Bool
}

protocol RecipeDetailsViewProtocol: AnyObject {
    func show(_ recipe: RecipeDetailsViewModel)
}

protocol RecipeDetailsPresenterProtocol {
    func viewDidLoad()
    func didTapWebsite()
    func didTapShare()
}

final class RecipeDetailsPresenter: RecipeDetailsPresenterProtocol {
    weak var view: RecipeDetailsViewProtocol?

    private let recipe: Recipe
    private let wireframe: RecipeDetailsWireframeProtocol

    init(recipe: Recipe, wireframe: RecipeDetailsWireframeProtocol) {
        self.recipe = recipe
        self.wireframe = wireframe
    }

    /// Edamam's own page when there is one, otherwise the recipe's website.
    private var shareURL: URL? {
        recipe.shareURL ?? recipe.websiteURL
    }

    func viewDidLoad() {
        view?.show(RecipeDetailsViewModel(
            title: recipe.title,
            source: recipe.source.isEmpty ? "" : "From \(recipe.source)",
            healthLabels: recipe.healthLabels.joined(separator: " · "),
            ingredients: recipe.ingredients.map { "•  \($0)" }.joined(separator: "\n"),
            imageURL: recipe.imageURL,
            hasWebsite: recipe.websiteURL != nil,
            canShare: shareURL != nil
        ))
    }

    func didTapWebsite() {
        recipe.websiteURL.map(wireframe.openWebsite)
    }

    func didTapShare() {
        shareURL.map(wireframe.share)
    }
}
