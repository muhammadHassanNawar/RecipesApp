import Foundation

protocol SearchHistoryStoreProtocol {
    /// Newest first.
    var searches: [String] { get }
    func add(_ search: String)
}

/// Keeps the last ten successful searches. Used from the main thread only.
final class SearchHistoryStore: SearchHistoryStoreProtocol {
    static let limit = 10
    private static let key = "recentSearches"

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    var searches: [String] {
        defaults.stringArray(forKey: Self.key) ?? []
    }

    func add(_ search: String) {
        let others = searches.filter { $0.lowercased() != search.lowercased() }
        defaults.set(Array(([search] + others).prefix(Self.limit)), forKey: Self.key)
    }
}
