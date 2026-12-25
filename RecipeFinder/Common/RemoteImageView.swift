import UIKit

/// Shows an image from the network, with a placeholder while it loads or when there is none.
final class RemoteImageView: UIImageView {
    private var request: Cancellable?

    private let placeholder: UIImageView = {
        let view = UIImageView(image: UIImage(systemName: "fork.knife"))
        view.tintColor = .tertiaryLabel
        view.contentMode = .scaleAspectFit
        view.translatesAutoresizingMaskIntoConstraints = false
        return view
    }()

    init() {
        super.init(frame: .zero)
        contentMode = .scaleAspectFill
        clipsToBounds = true
        backgroundColor = .secondarySystemBackground
        addSubview(placeholder)
        NSLayoutConstraint.activate([
            placeholder.centerXAnchor.constraint(equalTo: centerXAnchor),
            placeholder.centerYAnchor.constraint(equalTo: centerYAnchor),
            placeholder.widthAnchor.constraint(equalToConstant: 32),
            placeholder.heightAnchor.constraint(equalToConstant: 32)
        ])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not used")
    }

    deinit {
        request?.cancel()
    }

    func load(_ url: URL?, with loader: ImageLoaderProtocol) {
        reset()
        guard let url = url else { return }
        request = loader.loadImage(from: url) { [weak self] image in
            self?.image = image
            self?.placeholder.isHidden = image != nil
        }
    }

    func reset() {
        request?.cancel()
        request = nil
        image = nil
        placeholder.isHidden = false
    }
}
