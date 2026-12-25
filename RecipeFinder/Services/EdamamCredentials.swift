import Foundation

struct EdamamCredentials: Equatable {
    let appID: String
    let appKey: String
    /// Sent only when the Edamam application tracks active users.
    let userID: String?

    init?(appID: String?, appKey: String?, userID: String? = nil) {
        guard let appID = appID, !appID.isEmpty, let appKey = appKey, !appKey.isEmpty else { return nil }
        self.appID = appID
        self.appKey = appKey
        self.userID = userID?.isEmpty == false ? userID : nil
    }

    /// HTTP Basic authentication, with the application ID as the user and the key as the password.
    var authorization: String {
        "Basic " + Data("\(appID):\(appKey)".utf8).base64EncodedString()
    }

    /// Reads the values that `Config/Secrets.xcconfig` puts in Info.plist.
    init?(bundle: Bundle) {
        self.init(appID: bundle.object(forInfoDictionaryKey: "EdamamAppID") as? String,
                  appKey: bundle.object(forInfoDictionaryKey: "EdamamAppKey") as? String,
                  userID: bundle.object(forInfoDictionaryKey: "EdamamUserID") as? String)
    }
}
