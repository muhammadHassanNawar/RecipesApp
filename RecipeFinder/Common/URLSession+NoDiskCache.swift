import Foundation

extension URLSession {
    /// Keeps no answers on disk, because Edamam limits what an app may store.
    static func withoutDiskCache() -> URLSession {
        let configuration = URLSessionConfiguration.default
        configuration.urlCache = nil
        return URLSession(configuration: configuration)
    }
}
