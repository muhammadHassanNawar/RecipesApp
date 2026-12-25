import SafariServices
import UIKit

protocol RecipeDetailsWireframeProtocol {
    func openWebsite(_ url: URL)
    func share(_ url: URL)
}

final class RecipeDetailsWireframe: RecipeDetailsWireframeProtocol {
    weak var viewController: UIViewController?

    func openWebsite(_ url: URL) {
        viewController?.present(SFSafariViewController(url: url), animated: true)
    }

    func share(_ url: URL) {
        let sheet = UIActivityViewController(activityItems: [url], applicationActivities: nil)
        sheet.popoverPresentationController?.barButtonItem = viewController?.navigationItem.rightBarButtonItem
        viewController?.present(sheet, animated: true)
    }
}
