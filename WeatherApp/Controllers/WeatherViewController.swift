import UIKit

/// Main screen. Classic MVC: this controller owns the view hierarchy, asks the
/// `WeatherService` (model layer) for a `WeatherReport`, and pushes the result
/// into passive views. No business logic lives in the views.
final class WeatherViewController: UIViewController {

    // MARK: - Dependencies

    private let service: WeatherService
    private let locationService = LocationService()

    // MARK: - State

    private var report: WeatherReport?
    private var loadTask: Task<Void, Never>?

    // MARK: - Views

    private let backgroundView = GradientBackgroundView()
    private let scrollView = UIScrollView()
    private let contentStack = UIStackView()
    private let currentConditionsView = CurrentConditionsView()
    private let activityIndicator = UIActivityIndicatorView(style: .large)

    private lazy var hourlyCollectionView: UICollectionView = {
        let layout = UICollectionViewFlowLayout()
        layout.scrollDirection = .horizontal
        layout.itemSize = CGSize(width: 64, height: 108)
        layout.minimumLineSpacing = 10
        layout.sectionInset = UIEdgeInsets(top: 0, left: 16, bottom: 0, right: 16)

        let collectionView = UICollectionView(frame: .zero, collectionViewLayout: layout)
        collectionView.backgroundColor = .clear
        collectionView.showsHorizontalScrollIndicator = false
        collectionView.register(HourlyForecastCell.self,
                                forCellWithReuseIdentifier: HourlyForecastCell.reuseIdentifier)
        collectionView.dataSource = self
        return collectionView
    }()

    private lazy var dailyTableView: UITableView = {
        let tableView = UITableView(frame: .zero, style: .plain)
        tableView.backgroundColor = .white.withAlphaComponent(0.14)
        tableView.layer.cornerRadius = 16
        tableView.layer.cornerCurve = .continuous
        tableView.separatorColor = .white.withAlphaComponent(0.25)
        tableView.separatorInset = UIEdgeInsets(top: 0, left: 16, bottom: 0, right: 16)
        tableView.isScrollEnabled = false
        tableView.rowHeight = Self.dailyRowHeight
        tableView.register(DailyForecastCell.self,
                           forCellReuseIdentifier: DailyForecastCell.reuseIdentifier)
        tableView.dataSource = self
        return tableView
    }()

    private static let dailyRowHeight: CGFloat = 48

    // MARK: - Lifecycle

    init(service: WeatherService) {
        self.service = service
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func viewDidLoad() {
        super.viewDidLoad()
        configureNavigationBar()
        configureLayout()
        loadWeatherForCurrentLocation()
    }

    // MARK: - Setup

    private func configureNavigationBar() {
        let appearance = UINavigationBarAppearance()
        appearance.configureWithTransparentBackground()
        appearance.titleTextAttributes = [.foregroundColor: UIColor.white]
        navigationController?.navigationBar.standardAppearance = appearance
        navigationController?.navigationBar.scrollEdgeAppearance = appearance
        navigationController?.navigationBar.tintColor = .white

        navigationItem.leftBarButtonItem = UIBarButtonItem(
            image: UIImage(systemName: "location.fill"),
            style: .plain,
            target: self,
            action: #selector(locationTapped)
        )
        navigationItem.rightBarButtonItem = UIBarButtonItem(
            image: UIImage(systemName: "magnifyingglass"),
            style: .plain,
            target: self,
            action: #selector(searchTapped)
        )
    }

    private func configureLayout() {
        backgroundView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(backgroundView)

        scrollView.translatesAutoresizingMaskIntoConstraints = false
        scrollView.alwaysBounceVertical = true
        view.addSubview(scrollView)

        contentStack.axis = .vertical
        contentStack.spacing = 24
        contentStack.translatesAutoresizingMaskIntoConstraints = false
        scrollView.addSubview(contentStack)

        let hourlyTitle = sectionTitleLabel("HOURLY FORECAST")
        let dailyTitle = sectionTitleLabel("5-DAY FORECAST")

        contentStack.addArrangedSubview(currentConditionsView)
        contentStack.addArrangedSubview(hourlyTitle)
        contentStack.addArrangedSubview(hourlyCollectionView)
        contentStack.addArrangedSubview(dailyTitle)
        contentStack.addArrangedSubview(dailyTableView)
        contentStack.setCustomSpacing(8, after: hourlyTitle)
        contentStack.setCustomSpacing(8, after: dailyTitle)

        activityIndicator.color = .white
        activityIndicator.hidesWhenStopped = true
        activityIndicator.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(activityIndicator)

        NSLayoutConstraint.activate([
            backgroundView.topAnchor.constraint(equalTo: view.topAnchor),
            backgroundView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            backgroundView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            backgroundView.bottomAnchor.constraint(equalTo: view.bottomAnchor),

            scrollView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: view.bottomAnchor),

            contentStack.topAnchor.constraint(equalTo: scrollView.contentLayoutGuide.topAnchor, constant: 8),
            contentStack.leadingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.leadingAnchor, constant: 20),
            contentStack.trailingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.trailingAnchor, constant: -20),
            contentStack.bottomAnchor.constraint(equalTo: scrollView.contentLayoutGuide.bottomAnchor, constant: -24),
            contentStack.widthAnchor.constraint(equalTo: scrollView.frameLayoutGuide.widthAnchor, constant: -40),

            hourlyCollectionView.heightAnchor.constraint(equalToConstant: 108),
            dailyTableView.heightAnchor.constraint(equalToConstant: Self.dailyRowHeight * 5),

            activityIndicator.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            activityIndicator.centerYAnchor.constraint(equalTo: view.centerYAnchor)
        ])

        // Hourly cells escape the stack's horizontal insets so they scroll edge to edge.
        hourlyCollectionView.clipsToBounds = false
        contentStack.isHidden = true
        backgroundView.setColors(WeatherTheme.theme(for: .clear).gradientColors, animated: false)
    }

    private func sectionTitleLabel(_ text: String) -> UILabel {
        let label = UILabel()
        label.text = text
        label.font = .systemFont(ofSize: 13, weight: .semibold)
        label.textColor = .white.withAlphaComponent(0.7)
        return label
    }

    // MARK: - Loading

    private func loadWeatherForCurrentLocation() {
        load {
            do {
                let coordinate = try await self.locationService.currentCoordinate()
                return try await self.service.report(near: coordinate)
            } catch is LocationService.LocationError {
                // No location permission in the simulator is the common case —
                // quietly fall back to the default city.
                return try await self.service.report(for: AppEnvironment.fallbackCity)
            }
        }
    }

    private func loadWeather(for city: City) {
        load { try await self.service.report(for: city) }
    }

    private func load(_ operation: @escaping () async throws -> WeatherReport) {
        loadTask?.cancel()
        activityIndicator.startAnimating()

        loadTask = Task { [weak self] in
            guard let self else { return }
            do {
                let report = try await operation()
                guard !Task.isCancelled else { return }
                self.apply(report)
            } catch {
                guard !Task.isCancelled else { return }
                self.presentError(error)
            }
            self.activityIndicator.stopAnimating()
        }
    }

    private func apply(_ report: WeatherReport) {
        let isFirstLoad = self.report == nil
        self.report = report

        title = report.city.name
        let theme = WeatherTheme.theme(for: report.current.condition)
        backgroundView.setColors(theme.gradientColors, animated: !isFirstLoad)
        currentConditionsView.update(with: report.current, theme: theme, animated: !isFirstLoad)
        hourlyCollectionView.reloadData()
        dailyTableView.reloadData()

        if isFirstLoad {
            contentStack.isHidden = false
            contentStack.alpha = 0
            contentStack.transform = CGAffineTransform(translationX: 0, y: 16)
            UIView.animate(withDuration: 0.5, delay: 0.05, options: .curveEaseOut) {
                self.contentStack.alpha = 1
                self.contentStack.transform = .identity
            }
        }
    }

    private func presentError(_ error: Error) {
        let alert = UIAlertController(
            title: "Couldn't Load Weather",
            message: error.localizedDescription,
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }

    // MARK: - Actions

    @objc private func locationTapped() {
        loadWeatherForCurrentLocation()
    }

    @objc private func searchTapped() {
        let searchController = CitySearchViewController(service: service)
        searchController.onCitySelected = { [weak self] city in
            self?.loadWeather(for: city)
        }
        let navigation = UINavigationController(rootViewController: searchController)
        if let sheet = navigation.sheetPresentationController {
            sheet.detents = [.medium(), .large()]
            sheet.prefersGrabberVisible = true
        }
        present(navigation, animated: true)
    }
}

// MARK: - UICollectionViewDataSource (hourly)

extension WeatherViewController: UICollectionViewDataSource {

    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        report?.hourly.count ?? 0
    }

    func collectionView(_ collectionView: UICollectionView,
                        cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let cell = collectionView.dequeueReusableCell(
            withReuseIdentifier: HourlyForecastCell.reuseIdentifier,
            for: indexPath
        ) as! HourlyForecastCell
        if let forecast = report?.hourly[indexPath.item] {
            cell.configure(with: forecast, isNow: indexPath.item == 0)
        }
        return cell
    }
}

// MARK: - UITableViewDataSource (5-day)

extension WeatherViewController: UITableViewDataSource {

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        report?.daily.count ?? 0
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(
            withIdentifier: DailyForecastCell.reuseIdentifier,
            for: indexPath
        ) as! DailyForecastCell
        if let forecast = report?.daily[indexPath.row] {
            cell.configure(with: forecast, isFirst: indexPath.row == 0)
        }
        return cell
    }
}
