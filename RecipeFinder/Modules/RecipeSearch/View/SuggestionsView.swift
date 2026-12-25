import UIKit

/// The recent searches, shown over the results while the search field is empty.
final class SuggestionsView: UITableView {
    var onSelect: ((String) -> Void)?

    private var suggestions: [String] = []

    init() {
        super.init(frame: .zero, style: .plain)
        accessibilityIdentifier = "suggestions"
        register(UITableViewCell.self)
        dataSource = self
        delegate = self
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not used")
    }

    func show(_ suggestions: [String]) {
        self.suggestions = suggestions
        reloadData()
    }
}

extension SuggestionsView: UITableViewDataSource, UITableViewDelegate {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        suggestions.count
    }

    func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        "Recent searches"
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeue(UITableViewCell.self, for: indexPath)
        var content = cell.defaultContentConfiguration()
        content.text = suggestions[indexPath.row]
        content.image = UIImage(systemName: "clock.arrow.circlepath")
        cell.contentConfiguration = content
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        onSelect?(suggestions[indexPath.row])
    }
}
