import UIKit

/// Sits below the last recipe while the next page loads, or offers to try again after it failed.
final class PagingFooterView: UIView {
    var onRetry: (() -> Void)?

    private let spinner = UIActivityIndicatorView(style: .medium)
    private let retryButton = UIButton(configuration: .plain())

    init() {
        super.init(frame: CGRect(x: 0, y: 0, width: 0, height: 60))
        retryButton.setTitle("Couldn’t load more. Try again", for: .normal)
        retryButton.addAction(UIAction { [weak self] _ in self?.onRetry?() }, for: .touchUpInside)
        for view in [spinner, retryButton] {
            view.translatesAutoresizingMaskIntoConstraints = false
            addSubview(view)
            NSLayoutConstraint.activate([
                view.centerXAnchor.constraint(equalTo: centerXAnchor),
                view.centerYAnchor.constraint(equalTo: centerYAnchor)
            ])
        }
        show(.none)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not used")
    }

    func show(_ footer: PagingFooter) {
        retryButton.isHidden = footer != .failed
        if footer == .loading {
            spinner.startAnimating()
        } else {
            spinner.stopAnimating()
        }
    }
}
