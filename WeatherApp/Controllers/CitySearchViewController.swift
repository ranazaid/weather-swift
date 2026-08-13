import UIKit

/// Modal city search backed by the weather service's geocoding.
/// Debounces keystrokes by cancelling the in-flight search task.
final class CitySearchViewController: UIViewController {

    var onCitySelected: ((City) -> Void)?

    private let service: WeatherService
    private var results: [City] = []
    private var searchTask: Task<Void, Never>?

    private let searchBar = UISearchBar()
    private let tableView = UITableView()
    private let emptyLabel: UILabel = {
        let label = UILabel()
        label.text = "Search for a city to see its weather."
        label.font = .systemFont(ofSize: 15)
        label.textColor = .secondaryLabel
        label.textAlignment = .center
        label.numberOfLines = 0
        return label
    }()

    init(service: WeatherService) {
        self.service = service
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func viewDidLoad() {
        super.viewDidLoad()

        title = "Search City"
        view.backgroundColor = .systemBackground
        navigationItem.rightBarButtonItem = UIBarButtonItem(
            barButtonSystemItem: .close,
            target: self,
            action: #selector(closeTapped)
        )

        searchBar.placeholder = "City name"
        searchBar.delegate = self
        searchBar.searchBarStyle = .minimal
        searchBar.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(searchBar)

        tableView.dataSource = self
        tableView.delegate = self
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: "CityCell")
        tableView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(tableView)

        emptyLabel.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(emptyLabel)

        NSLayoutConstraint.activate([
            searchBar.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            searchBar.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 8),
            searchBar.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -8),

            tableView.topAnchor.constraint(equalTo: searchBar.bottomAnchor, constant: 4),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tableView.bottomAnchor.constraint(equalTo: view.bottomAnchor),

            emptyLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            emptyLabel.topAnchor.constraint(equalTo: searchBar.bottomAnchor, constant: 48),
            emptyLabel.leadingAnchor.constraint(greaterThanOrEqualTo: view.leadingAnchor, constant: 32)
        ])
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        searchBar.becomeFirstResponder()
    }

    @objc private func closeTapped() {
        dismiss(animated: true)
    }

    private func search(for query: String) {
        searchTask?.cancel()
        searchTask = Task { [weak self] in
            guard let self else { return }
            // Small debounce so we don't hit the service on every keystroke.
            try? await Task.sleep(nanoseconds: 250_000_000)
            guard !Task.isCancelled else { return }

            do {
                let cities = try await self.service.searchCities(matching: query)
                guard !Task.isCancelled else { return }
                self.results = cities
            } catch {
                guard !Task.isCancelled else { return }
                self.results = []
            }
            self.emptyLabel.text = self.results.isEmpty ? "No cities matched “\(query)”." : nil
            self.emptyLabel.isHidden = !self.results.isEmpty
            self.tableView.reloadData()
        }
    }
}

// MARK: - UISearchBarDelegate

extension CitySearchViewController: UISearchBarDelegate {

    func searchBar(_ searchBar: UISearchBar, textDidChange searchText: String) {
        let query = searchText.trimmingCharacters(in: .whitespaces)
        guard !query.isEmpty else {
            searchTask?.cancel()
            results = []
            emptyLabel.text = "Search for a city to see its weather."
            emptyLabel.isHidden = false
            tableView.reloadData()
            return
        }
        search(for: query)
    }
}

// MARK: - UITableViewDataSource / Delegate

extension CitySearchViewController: UITableViewDataSource, UITableViewDelegate {

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        results.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "CityCell", for: indexPath)
        var content = cell.defaultContentConfiguration()
        content.text = results[indexPath.row].displayName
        content.image = UIImage(systemName: "mappin.and.ellipse")
        cell.contentConfiguration = content
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        let city = results[indexPath.row]
        dismiss(animated: true) { [weak self] in
            self?.onCitySelected?(city)
        }
    }
}
