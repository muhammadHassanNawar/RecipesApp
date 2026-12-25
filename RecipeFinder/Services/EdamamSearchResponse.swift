import Foundation

/// The JSON that Edamam sends. Kept apart from `Recipe` so that API changes stay in this file.
struct EdamamSearchResponse: Decodable {
    private let hits: [Hit]
    private let links: Links?

    private enum CodingKeys: String, CodingKey {
        case hits
        case links = "_links"
    }

    var page: RecipePage {
        RecipePage(recipes: hits.compactMap { $0.recipe?.recipe }, nextPage: nextPage)
    }

    /// Every request carries the API keys, so the link is followed only to Edamam itself and over https.
    /// Keys that Edamam repeats in the link are removed, because they are sent in a header.
    private var nextPage: URL? {
        guard let url = URL(webAddress: links?.next?.href),
              url.scheme?.lowercased() == "https",
              url.host?.lowercased() == "api.edamam.com",
              var components = URLComponents(url: url, resolvingAgainstBaseURL: false) else { return nil }
        components.percentEncodedQueryItems?.removeAll { ["app_id", "app_key"].contains($0.name) }
        return components.url
    }
}

private struct Links: Decodable {
    struct Link: Decodable {
        let href: String
    }

    let next: Link?
}

private struct Hit: Decodable {
    let recipe: EdamamRecipe?

    private enum CodingKeys: String, CodingKey {
        case recipe
    }

    /// One malformed recipe is skipped instead of failing the whole page.
    init(from decoder: Decoder) throws {
        let container = try? decoder.container(keyedBy: CodingKeys.self)
        recipe = try? container?.decode(EdamamRecipe.self, forKey: .recipe)
    }
}

private struct EdamamRecipe: Decodable {
    let uri: String?
    let label: String
    let image: String?
    let source: String?
    let url: String?
    let shareAs: String?
    let healthLabels: [String]?
    let ingredientLines: [String]?

    var recipe: Recipe {
        Recipe(id: uri ?? url ?? label,
               title: label,
               source: source ?? "",
               imageURL: URL(webAddress: image),
               healthLabels: healthLabels ?? [],
               ingredients: ingredientLines ?? [],
               websiteURL: URL(webAddress: url),
               shareURL: URL(webAddress: shareAs))
    }
}
