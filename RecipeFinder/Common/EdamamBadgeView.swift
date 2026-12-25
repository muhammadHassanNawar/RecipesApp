import UIKit

/// Edamam's official "Powered by Edamam" badge, which must be shown wherever its data appears.
/// The artwork is used unchanged, as https://developer.edamam.com/attribution asks.
final class EdamamBadgeView: UIImageView {
    init() {
        super.init(frame: .zero)
        image = UIImage(named: "EdamamBadge")
        contentMode = .scaleAspectFit
        isAccessibilityElement = true
        accessibilityTraits = .image
        accessibilityLabel = "Powered by Edamam"
        translatesAutoresizingMaskIntoConstraints = false
        heightAnchor.constraint(equalToConstant: 40).isActive = true
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not used")
    }
}
