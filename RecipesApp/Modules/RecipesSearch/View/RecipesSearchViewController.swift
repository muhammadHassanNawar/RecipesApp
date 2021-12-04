//
//  RecipesSearchViewController.swift
//  RecipesApp
//
//  Created by Muhammad Hassan Nawar on 12/4/21.
//

import UIKit

protocol SearchView: AnyObject {
    func showMessage(text: String)
    func showSearchResults(with results: [RecipeData])
    func hideLoadingView()
    func showLoadingView()
    func dismissKeyboard()
    func removeSearchbarText()
    func updateSearchBarText(text: String)
    func updateFilterList(filters: [SearchType])
}

class RecipesSearchViewController: UIViewController {
    // MARK: - Properties And Outlets
    var presenter: RecipesSearchPresenter?
    private var recipes: [RecipeData] = []
    private let filtrCellHeight = 60.0
    private let filtrCellWidth = 150.0
    private var filters: [SearchType] = []
    private var selectedFilterIndex = 0
    @IBOutlet weak private var loadingView: UIActivityIndicatorView!
    @IBOutlet weak var filterCollectionView: UICollectionView!{
        didSet {
            setupCollectionView()
        }
    }
    @IBOutlet weak private var searchTermsField: UISearchBar!
    @IBOutlet weak private var RecipesTableView: UITableView!{
        didSet {
            setupTableView(RecipesTableView, RecipeCell.self)
        }
    }
    
    // MARK: - Lifecycle Methods
    override func viewDidLoad() {
        super.viewDidLoad()
        self.title = "Recipes Search"
        setupSearchBar()
        self.setupNavigationBar()
        presenter?.viewDidLoad()
    }
}

// MARK: - UI Search Bar Setup And Delegate
extension RecipesSearchViewController: UISearchBarDelegate {
    func setupSearchBar() {
        searchTermsField.delegate = self
        searchTermsField.barTintColor = UIColor.clear
        if #available(iOS 13.0, *) {
            searchTermsField.searchTextField.textColor = .black
        }
        searchTermsField.backgroundColor = UIColor.clear
        searchTermsField.isTranslucent = true
        searchTermsField.setBackgroundImage(UIImage(), for: .any, barMetrics: .default)
        searchTermsField.showsCancelButton = true
        let toolbar = UIToolbar()
        let flexSpace = UIBarButtonItem(barButtonSystemItem: .flexibleSpace,
                                        target: nil, action: nil)
        let doneButton = UIBarButtonItem(title: NSLocalizedString("Cancel", comment: ""), style: .done,
                                         target: self, action: #selector(clickCancelButtonOnKeyboard))
        toolbar.setItems([flexSpace, doneButton], animated: true)
        toolbar.sizeToFit()
        searchTermsField.inputAccessoryView = toolbar
    }
    
    @objc func clickCancelButtonOnKeyboard() {
        presenter?.didClickKeyboardCancelButton()
    }
    
    func searchBarSearchButtonClicked(_ searchBar: UISearchBar) {
        guard let text = searchBar.text else { return }
        presenter?.didPressSearch(searchText: text)
    }
    
    func searchBarCancelButtonClicked(_ searchBar: UISearchBar) {
        presenter?.searchBarCancelButtonClicked()
    }
}

// MARK: - View Protocol
extension RecipesSearchViewController: SearchView {
    func updateFilterList(filters: [SearchType]) {
        self.filters = filters
    }
    
    func updateSearchBarText(text: String) {
        self.searchTermsField.text = text
    }
    
    func dismissKeyboard() {
        self.searchTermsField.resignFirstResponder()
    }
    
    func removeSearchbarText() {
        self.searchTermsField.text = ""
    }
    
    func showMessage(text: String) {
        self.showMessageAlert(text)
    }
    
    func hideLoadingView() {
        loadingView.stopAnimating()
    }
    
    func showLoadingView() {
        loadingView.startAnimating()
    }
    
    func showSearchResults(with results: [RecipeData]) {
        recipes = results
        self.RecipesTableView.reloadData()
    }
}

// MARK: - UITableView Data Source
extension RecipesSearchViewController: UITableViewDataSource, UITableViewDelegate {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return recipes.count
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        return getConfiguredRecipeCell(tableView: tableView, for: indexPath)
    }
    
    func tableView(_ tableView: UITableView, willDisplay cell: UITableViewCell, forRowAt indexPath: IndexPath) {
        if indexPath.row == (recipes.count) - 1 {
            presenter?.didScrollToLast()
        }
    }
    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        presenter?.didSelectRowInRecipesTable(index: indexPath.row)
    }
    
    func getConfiguredRecipeCell(tableView: UITableView, for index: IndexPath) -> UITableViewCell {
        let recipe = recipes[index.row].recipe
        let cell: RecipeCell? = tableView.dequeueReusableCell(for: index)
        cell?.configure(recipe)
        return cell ?? UITableViewCell()
    }
    
    func setupTableView(_ tableView: UITableView,_ cellType: UITableViewCell.Type) {
        tableView.delegate = self
        tableView.dataSource = self
        tableView.keyboardDismissMode = .onDrag
        tableView.tableFooterView = UIView()
        tableView.register(cellType)
    }
}

extension RecipesSearchViewController: UICollectionViewDelegate, UICollectionViewDataSource {
    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        return filters.count
    }
    
    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        guard let cell: FilterCell = collectionView.cell(for: indexPath) else { return UICollectionViewCell() }
        let selected = indexPath.item == selectedFilterIndex ? true : false
        cell.configure(filters[indexPath.item].identifier, selected)
        return cell
    }
    
    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        selectedFilterIndex = indexPath.item
        let newIndex = IndexPath(row: selectedFilterIndex, section: 0)
        filterCollectionView.scrollToItem(at: newIndex, at: UICollectionView.ScrollPosition.left, animated: true)
        filterCollectionView.reloadData()
        presenter?.didSelectFilter(searchType: filters[indexPath.item], searchText: searchTermsField.text ?? "")
    }
    
    func setupCollectionView() {
        filterCollectionView.delegate = self
        filterCollectionView.dataSource = self
        filterCollectionView.backgroundColor = UIColor.clear
        let layout = UICollectionViewFlowLayout()
        layout.scrollDirection = .horizontal
        self.filterCollectionView.collectionViewLayout = layout
        filterCollectionView.register(type: FilterCell.self)
    }
}

extension RecipesSearchViewController: UICollectionViewDelegateFlowLayout{
    func collectionView(_ collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout, sizeForItemAt indexPath: IndexPath) -> CGSize {
        return CGSize(width: filtrCellWidth , height: filtrCellHeight)
    }
}
