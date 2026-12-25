import UIKit

final class RecipeSearchViewController: UIViewController {
    private typealias DataSource = UITableViewDiffableDataSource<Int, RecipeRow>

    private let presenter: RecipeSearchPresenterProtocol
    private let imageLoader: ImageLoaderProtocol

    private let searchBar = UISearchBar()
    private let filterControl = UISegmentedControl()
    private let edamamBadge = EdamamBadgeView()
    private let tableView = UITableView(frame: .zero, style: .plain)
    private let pagingFooter = PagingFooterView()
    private let messageView = ScreenMessageView()
    private let spinner = UIActivityIndicatorView(style: .large)
    private let suggestionsView = SuggestionsView()

    private var rows: [RecipeRow] = []
    private lazy var dataSource = DataSource(tableView: tableView) { [imageLoader] tableView, indexPath, row in
        let cell = tableView.dequeue(RecipeCell.self, for: indexPath)
        cell.configure(with: row, imageLoader: imageLoader)
        cell.accessibilityIdentifier = "recipe-\(indexPath.row)"
        return cell
    }

    init(presenter: RecipeSearchPresenterProtocol, imageLoader: ImageLoaderProtocol) {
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
        title = "Recipe Finder"
        navigationItem.backButtonDisplayMode = .minimal
        view.backgroundColor = .systemBackground
        setUpSearchBar()
        setUpFilters()
        setUpTable()
        setUpOverlays()
        setUpLayout()
        presenter.viewDidLoad()
    }
}

// MARK: - Set-up

private extension RecipeSearchViewController {
    func setUpSearchBar() {
        searchBar.delegate = self
        searchBar.placeholder = "Ingredient or dish"
        searchBar.searchBarStyle = .minimal
        searchBar.autocapitalizationType = .none
        // The return key stays on, so that an empty search is answered with an explanation.
        searchBar.enablesReturnKeyAutomatically = false
    }

    func setUpFilters() {
        filterControl.accessibilityIdentifier = "filters"
        filterControl.addAction(UIAction { [weak self] _ in
            guard let self = self else { return }
            self.presenter.didSelectFilter(at: self.filterControl.selectedSegmentIndex)
        }, for: .valueChanged)
    }

    func setUpTable() {
        tableView.accessibilityIdentifier = "recipes"
        tableView.register(RecipeCell.self)
        tableView.delegate = self
        tableView.keyboardDismissMode = .onDrag
        tableView.rowHeight = UITableView.automaticDimension
        tableView.estimatedRowHeight = 116
        tableView.tableFooterView = pagingFooter
        pagingFooter.onRetry = { [presenter] in presenter.didTapRetry() }
    }

    func setUpOverlays() {
        spinner.hidesWhenStopped = true
        suggestionsView.isHidden = true
        suggestionsView.onSelect = { [presenter] in presenter.didSelectSuggestion($0) }
        messageView.onRetry = { [presenter] in presenter.didTapRetry() }
    }

    func setUpLayout() {
        [searchBar, filterControl, edamamBadge, tableView, messageView, spinner, suggestionsView].forEach {
            $0.translatesAutoresizingMaskIntoConstraints = false
            view.addSubview($0)
        }
        let safeArea = view.safeAreaLayoutGuide
        NSLayoutConstraint.activate([
            searchBar.topAnchor.constraint(equalTo: safeArea.topAnchor),
            searchBar.leadingAnchor.constraint(equalTo: safeArea.leadingAnchor, constant: 8),
            searchBar.trailingAnchor.constraint(equalTo: safeArea.trailingAnchor, constant: -8),

            filterControl.topAnchor.constraint(equalTo: searchBar.bottomAnchor, constant: 4),
            filterControl.leadingAnchor.constraint(equalTo: safeArea.leadingAnchor, constant: 16),
            filterControl.trailingAnchor.constraint(equalTo: safeArea.trailingAnchor, constant: -16),

            // Outside the table, so that it stays visible while the results scroll.
            edamamBadge.topAnchor.constraint(equalTo: filterControl.bottomAnchor, constant: 6),
            edamamBadge.centerXAnchor.constraint(equalTo: safeArea.centerXAnchor),
            edamamBadge.widthAnchor.constraint(equalToConstant: 200),

            tableView.topAnchor.constraint(equalTo: edamamBadge.bottomAnchor, constant: 4),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tableView.bottomAnchor.constraint(equalTo: view.bottomAnchor),

            messageView.topAnchor.constraint(equalTo: edamamBadge.bottomAnchor),
            messageView.leadingAnchor.constraint(equalTo: safeArea.leadingAnchor),
            messageView.trailingAnchor.constraint(equalTo: safeArea.trailingAnchor),
            messageView.bottomAnchor.constraint(equalTo: view.keyboardLayoutGuide.topAnchor),

            spinner.centerXAnchor.constraint(equalTo: messageView.centerXAnchor),
            spinner.centerYAnchor.constraint(equalTo: messageView.centerYAnchor),

            suggestionsView.topAnchor.constraint(equalTo: searchBar.bottomAnchor),
            suggestionsView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            suggestionsView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            suggestionsView.bottomAnchor.constraint(equalTo: view.keyboardLayoutGuide.topAnchor)
        ])
    }

    func show(_ newRows: [RecipeRow]) {
        guard newRows != rows else { return }
        rows = newRows
        var snapshot = NSDiffableDataSourceSnapshot<Int, RecipeRow>()
        snapshot.appendSections([0])
        snapshot.appendItems(newRows)
        dataSource.apply(snapshot, animatingDifferences: false)
    }
}

// MARK: - View protocol

extension RecipeSearchViewController: RecipeSearchViewProtocol {
    func showFilters(_ titles: [String], selectedIndex: Int) {
        filterControl.removeAllSegments()
        for (index, title) in titles.enumerated() {
            filterControl.insertSegment(withTitle: title, at: index, animated: false)
        }
        filterControl.selectedSegmentIndex = selectedIndex
    }

    func render(_ state: RecipeSearchViewState) {
        messageView.isHidden = true
        tableView.isHidden = true
        spinner.stopAnimating()

        switch state {
        case .message(let message):
            messageView.show(message)
            messageView.isHidden = false
        case .loading:
            show([])
            spinner.startAnimating()
        case .results(let newRows, let footer):
            show(newRows)
            pagingFooter.show(footer)
            tableView.isHidden = false
        }
    }

    func showSuggestions(_ suggestions: [String]) {
        suggestionsView.show(suggestions)
        suggestionsView.isHidden = false
    }

    func hideSuggestions() {
        suggestionsView.isHidden = true
    }

    func setSearchText(_ text: String) {
        searchBar.text = text
    }

    func endEditing() {
        searchBar.resignFirstResponder()
    }

    func showAlert(_ message: String) {
        let alert = UIAlertController(title: nil, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }
}

// MARK: - Search bar

extension RecipeSearchViewController: UISearchBarDelegate {
    func searchBarTextDidBeginEditing(_ searchBar: UISearchBar) {
        searchBar.setShowsCancelButton(true, animated: true)
        presenter.didEditSearchText(searchBar.text ?? "")
    }

    func searchBar(_ searchBar: UISearchBar, textDidChange searchText: String) {
        presenter.didEditSearchText(searchText)
    }

    func searchBarTextDidEndEditing(_ searchBar: UISearchBar) {
        searchBar.setShowsCancelButton(false, animated: true)
        presenter.didEndEditing()
    }

    func searchBarSearchButtonClicked(_ searchBar: UISearchBar) {
        presenter.didTapSearch(searchBar.text ?? "")
    }

    func searchBarCancelButtonClicked(_ searchBar: UISearchBar) {
        presenter.didTapCancel()
    }
}

// MARK: - Recipes table

extension RecipeSearchViewController: UITableViewDelegate {
    func tableView(_ tableView: UITableView, willDisplay cell: UITableViewCell, forRowAt indexPath: IndexPath) {
        // The answer may change the table, which isn't allowed while it is laying out its cells.
        DispatchQueue.main.async { [presenter] in
            presenter.willShowRecipe(at: indexPath.row)
        }
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        presenter.didSelectRecipe(at: indexPath.row)
    }
}
