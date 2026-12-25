import Foundation

extension URL {
    /// Accepts only complete http(s) addresses.
    /// `SFSafariViewController` raises an exception for any other kind.
    init?(webAddress: String?) {
        guard let webAddress = webAddress,
              let url = URL(string: webAddress),
              let scheme = url.scheme?.lowercased(),
              ["http", "https"].contains(scheme),
              url.host?.isEmpty == false else { return nil }
        self = url
    }
}
