import UIKit

final class RecipeCell: UITableViewCell {
    private let recipeImageView = RemoteImageView()
    private let titleLabel = UILabel()
    private let sourceLabel = UILabel()
    private let healthLabelsLabel = UILabel()

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        setUpViews()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not used")
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        recipeImageView.reset()
    }

    func configure(with row: RecipeRow, imageLoader: ImageLoaderProtocol) {
        titleLabel.text = row.title
        sourceLabel.text = row.source
        sourceLabel.isHidden = row.source.isEmpty
        healthLabelsLabel.text = row.healthLabels
        healthLabelsLabel.isHidden = row.healthLabels.isEmpty
        recipeImageView.load(row.imageURL, with: imageLoader)
    }

    private func setUpViews() {
        accessibilityTraits.insert(.button)
        recipeImageView.layer.cornerRadius = 12

        titleLabel.font = .preferredFont(forTextStyle: .headline)
        titleLabel.numberOfLines = 2
        sourceLabel.font = .preferredFont(forTextStyle: .subheadline)
        sourceLabel.textColor = UIColor(named: "AccentColor")
        healthLabelsLabel.font = .preferredFont(forTextStyle: .caption1)
        healthLabelsLabel.textColor = .secondaryLabel
        healthLabelsLabel.numberOfLines = 2
        [titleLabel, sourceLabel, healthLabelsLabel].forEach { $0.adjustsFontForContentSizeCategory = true }

        let textStack = UIStackView(arrangedSubviews: [titleLabel, sourceLabel, healthLabelsLabel])
        textStack.axis = .vertical
        textStack.spacing = 4

        let stack = UIStackView(arrangedSubviews: [recipeImageView, textStack])
        stack.spacing = 14
        stack.alignment = .center
        stack.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(stack)

        // The table briefly gives new cells its own estimated height, which this constraint must not fight.
        let bottom = stack.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -10)
        bottom.priority = .defaultHigh
        NSLayoutConstraint.activate([
            recipeImageView.widthAnchor.constraint(equalToConstant: 96),
            recipeImageView.heightAnchor.constraint(equalToConstant: 96),
            stack.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 10),
            stack.leadingAnchor.constraint(equalTo: contentView.layoutMarginsGuide.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: contentView.layoutMarginsGuide.trailingAnchor),
            bottom
        ])
    }
}
