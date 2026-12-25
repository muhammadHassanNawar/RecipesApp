import UIKit

final class RecipeDetailsViewController: UIViewController {
    private let presenter: RecipeDetailsPresenterProtocol
    private let imageLoader: ImageLoaderProtocol

    private let imageView = RemoteImageView()
    private let titleLabel = RecipeDetailsViewController.makeLabel(.title2)
    private let sourceLabel = RecipeDetailsViewController.makeLabel(.subheadline, color: UIColor(named: "AccentColor"))
    private let healthLabelsLabel = RecipeDetailsViewController.makeLabel(.footnote, color: .secondaryLabel)
    private let ingredientsHeader = RecipeDetailsViewController.makeLabel(.headline)
    private let ingredientsLabel = RecipeDetailsViewController.makeLabel(.body)
    private let websiteButton = UIButton(configuration: .borderedProminent())
    private let creditLabel = RecipeDetailsViewController.makeLabel(.caption1, color: .secondaryLabel)

    init(presenter: RecipeDetailsPresenterProtocol, imageLoader: ImageLoaderProtocol) {
        self.presenter = presenter
        self.imageLoader = imageLoader
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not used")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Recipe"
        navigationItem.largeTitleDisplayMode = .never
        view.backgroundColor = .systemBackground
        setUpContent()
        setUpLayout()
        presenter.viewDidLoad()
    }

    private static func makeLabel(_ style: UIFont.TextStyle, color: UIColor? = .label) -> UILabel {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: style)
        label.adjustsFontForContentSizeCategory = true
        label.textColor = color
        label.numberOfLines = 0
        return label
    }

    private func setUpContent() {
        titleLabel.accessibilityTraits = .header
        titleLabel.accessibilityIdentifier = "recipeTitle"
        ingredientsHeader.accessibilityTraits = .header
        ingredientsHeader.text = "Ingredients"
        creditLabel.text = "Recipe data by Edamam"
        creditLabel.textAlignment = .center
        websiteButton.configuration?.buttonSize = .large
        websiteButton.setTitle("View Full Recipe", for: .normal)
        websiteButton.addAction(UIAction { [presenter] _ in presenter.didTapWebsite() }, for: .touchUpInside)
    }

    private func setUpLayout() {
        let textStack = UIStackView(arrangedSubviews: [
            titleLabel, sourceLabel, healthLabelsLabel, ingredientsHeader, ingredientsLabel, websiteButton, creditLabel
        ])
        textStack.axis = .vertical
        textStack.spacing = 8
        textStack.setCustomSpacing(24, after: healthLabelsLabel)
        textStack.setCustomSpacing(28, after: ingredientsLabel)
        textStack.setCustomSpacing(16, after: websiteButton)

        let scrollView = UIScrollView()
        [scrollView, imageView, textStack].forEach { $0.translatesAutoresizingMaskIntoConstraints = false }
        view.addSubview(scrollView)
        scrollView.addSubview(imageView)
        scrollView.addSubview(textStack)

        let content = scrollView.contentLayoutGuide
        let frame = scrollView.frameLayoutGuide
        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: view.topAnchor),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: view.bottomAnchor),

            imageView.topAnchor.constraint(equalTo: content.topAnchor),
            imageView.leadingAnchor.constraint(equalTo: content.leadingAnchor),
            imageView.trailingAnchor.constraint(equalTo: content.trailingAnchor),
            imageView.widthAnchor.constraint(equalTo: frame.widthAnchor),
            imageView.heightAnchor.constraint(equalToConstant: 280),

            textStack.topAnchor.constraint(equalTo: imageView.bottomAnchor, constant: 20),
            textStack.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: 20),
            textStack.trailingAnchor.constraint(equalTo: content.trailingAnchor, constant: -20),
            textStack.bottomAnchor.constraint(equalTo: content.bottomAnchor, constant: -24)
        ])
    }
}

// MARK: - View protocol

extension RecipeDetailsViewController: RecipeDetailsViewProtocol {
    func show(_ recipe: RecipeDetailsViewModel) {
        imageView.load(recipe.imageURL, with: imageLoader)
        titleLabel.text = recipe.title
        sourceLabel.text = recipe.source
        sourceLabel.isHidden = recipe.source.isEmpty
        healthLabelsLabel.text = recipe.healthLabels
        healthLabelsLabel.isHidden = recipe.healthLabels.isEmpty
        ingredientsLabel.text = recipe.ingredients
        ingredientsHeader.isHidden = recipe.ingredients.isEmpty
        ingredientsLabel.isHidden = recipe.ingredients.isEmpty
        websiteButton.isHidden = !recipe.hasWebsite
        if recipe.canShare {
            navigationItem.rightBarButtonItem = UIBarButtonItem(systemItem: .action, primaryAction: UIAction { [presenter] _ in
                presenter.didTapShare()
            })
        }
    }
}
