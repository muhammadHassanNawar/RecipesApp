#if DEBUG
import Foundation

/// Built-in recipes for UI tests and for trying the app without API keys.
/// Turned on by the `-useSampleData` launch argument, and left out of release builds.
final class SampleRecipeService: RecipeServiceProtocol {
    static let launchArgument = "-useSampleData"

    /// Searching for this word shows how the app behaves without a connection.
    private static let offlineSearch = "offline"
    private static let nextPage = URL(string: "https://example.com/page-2")

    func search(_ query: SearchQuery, filter: RecipeFilter, completion: @escaping Completion) -> Cancellable? {
        guard query.text != Self.offlineSearch else {
            completion(.failure(.offline))
            return nil
        }
        let matches = Self.recipes.filter { recipe in
            let matchesText = recipe.title.localizedCaseInsensitiveContains(query.text)
            let matchesFilter = filter == .all || recipe.healthLabels.contains(filter.title)
            return matchesText && matchesFilter
        }
        completion(.success(RecipePage(recipes: matches, nextPage: matches.isEmpty ? nil : Self.nextPage)))
        return nil
    }

    func loadPage(at url: URL, completion: @escaping Completion) -> Cancellable? {
        completion(.success(RecipePage(recipes: [], nextPage: nil)))
        return nil
    }

    private static let recipes = [
        sample("Tomato Basil Soup", labels: ["Vegan", "Low Sugar", "Dairy-Free"],
               ingredients: ["1 kg ripe tomatoes", "1 onion, chopped", "2 cloves garlic", "1 handful fresh basil"]),
        sample("Roasted Tomato Pasta", labels: ["Vegan", "Egg-Free", "Peanut-Free"],
               ingredients: ["400 g spaghetti", "500 g cherry tomatoes", "3 tbsp olive oil", "1 tsp chilli flakes"]),
        sample("Tomato and Feta Salad", labels: ["Keto", "Low Sugar", "Vegetarian"],
               ingredients: ["4 large tomatoes", "150 g feta", "1 small red onion", "2 tbsp olive oil"]),
        sample("Baked Eggs in Tomato Sauce", labels: ["Keto", "Vegetarian", "Gluten-Free"],
               ingredients: ["6 eggs", "800 g chopped tomatoes", "1 red pepper", "1 tsp cumin"]),
        sample("Lemon Herb Chicken", labels: ["Keto", "Low Sugar", "Gluten-Free"],
               ingredients: ["4 chicken thighs", "2 lemons", "1 bunch parsley", "2 cloves garlic"])
    ]

    private static func sample(_ title: String, labels: [String], ingredients: [String]) -> Recipe {
        Recipe(id: title, title: title, source: "Sample Kitchen", imageURL: nil, healthLabels: labels,
               ingredients: ingredients, websiteURL: URL(string: "https://example.com"),
               shareURL: URL(string: "https://example.com"))
    }
}

/// Starts empty on every launch, so that UI tests don't affect each other.
final class SampleSearchHistoryStore: SearchHistoryStoreProtocol {
    private(set) var searches: [String] = []

    func add(_ search: String) {
        searches = [search] + searches.filter { $0 != search }
    }
}
#endif
