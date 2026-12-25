import Foundation

struct Recipe: Equatable {
    let id: String
    let title: String
    let source: String
    let imageURL: URL?
    let healthLabels: [String]
    let ingredients: [String]
    let websiteURL: URL?
    let shareURL: URL?
}

struct RecipePage: Equatable {
    let recipes: [Recipe]
    /// `nil` on the last page.
    let nextPage: URL?
}
