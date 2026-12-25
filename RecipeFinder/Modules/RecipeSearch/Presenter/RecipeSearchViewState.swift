import Foundation

/// Everything the search screen can show. It is always exactly one of these.
enum RecipeSearchViewState: Equatable {
    case message(ScreenMessage)
    case loading
    case results([RecipeRow], footer: PagingFooter)
}

struct ScreenMessage: Equatable {
    let symbolName: String
    let title: String
    let detail: String
    var canRetry = false
}

struct RecipeRow: Hashable {
    let id: String
    let title: String
    let source: String
    let healthLabels: String
    let imageURL: URL?
}

enum PagingFooter: Equatable {
    case none
    case loading
    case failed
}
