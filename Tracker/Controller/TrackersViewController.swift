import UIKit

final class TrackersViewController: UIViewController {

    private let trackerStore: TrackerStore
    private let categoryStore: TrackerCategoryStore
    private let recordStore: TrackerRecordStore

    private var categories: [TrackerCategory] = []
    private var completedTrackers: Set<TrackerRecord> = []
    private var currentDate: Date = Date()
    private var currentFilter: TrackerFilter = FiltersStorage.shared.currentFilter

    private var dayTrackers: [Tracker] {
        let weekday = Calendar.current.component(.weekday, from: currentDate)
        return categories.flatMap { $0.trackers }.filter { tracker in
            tracker.schedule.isEmpty || tracker.schedule.contains { $0.calendarWeekday == weekday }
        }
    }

    private var visibleTrackers: [Tracker] {
        switch currentFilter {
        case .all, .today:
            return dayTrackers
        case .completed:
            return dayTrackers.filter { tracker in
                completedTrackers.contains {
                    $0.id == tracker.id && Calendar.current.isDate($0.date, inSameDayAs: currentDate)
                }
            }
        case .uncompleted:
            return dayTrackers.filter { tracker in
                !completedTrackers.contains {
                    $0.id == tracker.id && Calendar.current.isDate($0.date, inSameDayAs: currentDate)
                }
            }
        }
    }

    let collectionView: UICollectionView = {
        let layout = UICollectionViewFlowLayout()
        let width = UIScreen.main.bounds.width
        layout.itemSize = CGSize(width: (width - 32 - 7) / 2, height: 120)
        layout.minimumInteritemSpacing = 7
        layout.minimumLineSpacing = 16
        layout.sectionInset = UIEdgeInsets(top: 12, left: 16, bottom: 12, right: 16)
        let cv = UICollectionView(frame: .zero, collectionViewLayout: layout)
        cv.translatesAutoresizingMaskIntoConstraints = false
        return cv
    }()

    lazy var datePicker: UIDatePicker = {
        let dp = UIDatePicker()
        dp.datePickerMode = .date
        dp.preferredDatePickerStyle = .compact
        dp.addAction(UIAction { [weak self] _ in
            guard let self else { return }
            self.currentDate = self.datePicker.date
            self.updateUI()
        }, for: .valueChanged)
        return dp
    }()

    let stubImage: UIImageView = {
        let iv = UIImageView()
        iv.translatesAutoresizingMaskIntoConstraints = false
        iv.image = .ilerror
        return iv
    }()

    let stubLabel: UILabel = {
        let lbl = UILabel()
        lbl.translatesAutoresizingMaskIntoConstraints = false
        lbl.text = NSLocalizedString("main.empty", comment: "")
        lbl.font = .systemFont(ofSize: 12, weight: .medium)
        lbl.numberOfLines = 0
        lbl.textAlignment = .center
        return lbl
    }()

    let emptyFilterImage: UIImageView = {
        let iv = UIImageView()
        iv.translatesAutoresizingMaskIntoConstraints = false
        iv.image = .ilerror
        iv.isHidden = true
        return iv
    }()

    let emptyFilterLabel: UILabel = {
        let lbl = UILabel()
        lbl.translatesAutoresizingMaskIntoConstraints = false
        lbl.text = NSLocalizedString("filter.empty", comment: "")
        lbl.font = .systemFont(ofSize: 12, weight: .medium)
        lbl.numberOfLines = 0
        lbl.textAlignment = .center
        lbl.isHidden = true
        return lbl
    }()

    private lazy var filterButton: UIBarButtonItem = {
        let button = UIButton(type: .system)
        button.setTitle(NSLocalizedString("main.filters", comment: ""), for: .normal)
        button.setTitleColor(currentFilter.isActive ? .systemRed : .ypBlack, for: .normal)
        button.addAction(UIAction { [weak self] _ in
            AnalyticsService.shared.sendClick(screen: .main, item: .filter)
            self?.openFilters()
        }, for: .touchUpInside)
        return UIBarButtonItem(customView: button)
    }()

    init(persistence: PersistenceController) {
        let context = persistence.context
        self.trackerStore = TrackerStore(context: context)
        self.categoryStore = TrackerCategoryStore(context: context)
        self.recordStore = TrackerRecordStore(context: context)
        super.init(nibName: nil, bundle: nil)

        trackerStore.onChanges = { [weak self] in self?.reloadFromStores() }
        categoryStore.onChanges = { [weak self] in self?.reloadFromStores() }
        recordStore.onChanges = { [weak self] in self?.reloadFromStores() }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        setupNavBar()
        setupCollection()
        setupConstraints()
        reloadFromStores()
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        AnalyticsService.shared.sendOpen(screen: .main)
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        AnalyticsService.shared.sendClose(screen: .main)
    }

    private func setupUI() {
        view.backgroundColor = .ypWhite
        view.addSubview(collectionView)
        view.addSubview(stubImage)
        view.addSubview(stubLabel)
        view.addSubview(emptyFilterImage)
        view.addSubview(emptyFilterLabel)
    }

    private func setupCollection() {
        collectionView.dataSource = self
        collectionView.delegate = self
        collectionView.register(TrackerCell.self, forCellWithReuseIdentifier: TrackerCell.id)
        collectionView.backgroundColor = .clear
    }

    private func setupNavBar() {
        navigationController?.navigationBar.prefersLargeTitles = true
        navigationItem.title = NSLocalizedString("main.title", comment: "")

        let leftButton = UIBarButtonItem(
            image: UIImage(systemName: "plus"),
            primaryAction: UIAction { [weak self] _ in
                AnalyticsService.shared.sendClick(screen: .main, item: .addTrack)
                self?.addTracker()
            })
        navigationItem.leftBarButtonItem = leftButton

        let rightButton = UIBarButtonItem(customView: datePicker)
        navigationItem.rightBarButtonItem = rightButton

        navigationItem.rightBarButtonItems = [rightButton, filterButton]
    }

    private func setupConstraints() {
        NSLayoutConstraint.activate([
            collectionView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            collectionView.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor),
            collectionView.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor),
            collectionView.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor),

            stubImage.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            stubImage.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            stubImage.heightAnchor.constraint(equalToConstant: 80),
            stubImage.widthAnchor.constraint(equalToConstant: 80),

            stubLabel.topAnchor.constraint(equalTo: stubImage.bottomAnchor, constant: 8),
            stubLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),

            emptyFilterImage.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            emptyFilterImage.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            emptyFilterImage.heightAnchor.constraint(equalToConstant: 80),
            emptyFilterImage.widthAnchor.constraint(equalToConstant: 80),

            emptyFilterLabel.topAnchor.constraint(equalTo: emptyFilterImage.bottomAnchor, constant: 8),
            emptyFilterLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor)
        ])
    }

    private func reloadFromStores() {
        do {
            categories = try categoryStore.fetchCategories()
            completedTrackers = Set(try recordStore.fetchRecords())
            updateUI()
        } catch {
            print("reload error: \(error)")
        }
    }

    private func updateUI() {
        let hasDayTrackers = !dayTrackers.isEmpty
        let isEmpty = visibleTrackers.isEmpty

        stubImage.isHidden = hasDayTrackers
        stubLabel.isHidden = hasDayTrackers
        emptyFilterImage.isHidden = !(hasDayTrackers && isEmpty)
        emptyFilterLabel.isHidden = !(hasDayTrackers && isEmpty)
        collectionView.isHidden = isEmpty

        filterButton.customView?.isHidden = !hasDayTrackers

        if let button = filterButton.customView as? UIButton {
            button.setTitleColor(currentFilter.isActive ? .systemRed : .ypBlack, for: .normal)
        }

        collectionView.reloadData()
    }

    private func addTracker() {
        let vc = TrackerCreationViewController(categoryStore: categoryStore)
        vc.delegate = self
        let nav = UINavigationController(rootViewController: vc)
        present(nav, animated: true)
    }

    private func editTracker(_ tracker: Tracker) {
        let vc = TrackerCreationViewController(categoryStore: categoryStore, trackerToEdit: tracker)
        vc.delegate = self
        let nav = UINavigationController(rootViewController: vc)
        present(nav, animated: true)
    }

    private func deleteTracker(_ tracker: Tracker) {
        do {
            try trackerStore.deleteTracker(id: tracker.id)
        } catch {
            print("Failed to delete tracker: \(error)")
        }
    }

    private func openFilters() {
        let vc = FiltersViewController { [weak self] filter in
            self?.applyFilter(filter)
        }
        let nav = UINavigationController(rootViewController: vc)
        present(nav, animated: true)
    }

    private func applyFilter(_ filter: TrackerFilter) {
        currentFilter = filter
        if filter == .today {
            currentDate = Date()
            datePicker.date = currentDate
        }
        updateUI()
    }

    private func toggleTracker(_ tracker: Tracker) {
        if currentDate > Date() { return }

        let exists = completedTrackers.contains {
            $0.id == tracker.id && Calendar.current.isDate($0.date, inSameDayAs: currentDate)
        }

        do {
            if exists {
                try recordStore.removeRecord(trackerId: tracker.id, date: currentDate)
            } else {
                let record = TrackerRecord(date: currentDate, id: tracker.id)
                try recordStore.addRecord(record)
            }
        } catch {
            print("Failed to toggle tracker: \(error)")
        }
    }
}

extension TrackersViewController: UICollectionViewDelegate, UICollectionViewDataSource {

    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        visibleTrackers.count
    }

    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        guard let cell = collectionView.dequeueReusableCell(withReuseIdentifier: TrackerCell.id, for: indexPath) as? TrackerCell else {
            return UICollectionViewCell()
        }

        let tracker = visibleTrackers[indexPath.row]
        let isCompleted = completedTrackers.contains {
            $0.id == tracker.id && Calendar.current.isDate($0.date, inSameDayAs: currentDate)
        }
        let count = completedTrackers.filter { $0.id == tracker.id }.count

        cell.configure(with: tracker, isCompleted: isCompleted, count: count)
        cell.onPlusTapped = { [weak self] in
            AnalyticsService.shared.sendClick(screen: .main, item: .track)
            self?.toggleTracker(tracker)
        }
        return cell
    }

    func collectionView(
        _ collectionView: UICollectionView,
        contextMenuConfigurationForItemAt indexPath: IndexPath,
        point: CGPoint
    ) -> UIContextMenuConfiguration? {
        let tracker = visibleTrackers[indexPath.row]

        return UIContextMenuConfiguration(identifier: nil, previewProvider: nil) { [weak self] _ in
            let editAction = UIAction(
                title: NSLocalizedString("menu.edit", comment: ""),
                image: UIImage(systemName: "pencil")
            ) { _ in
                AnalyticsService.shared.sendClick(screen: .main, item: .edit)
                self?.editTracker(tracker)
            }

            let deleteAction = UIAction(
                title: NSLocalizedString("menu.delete", comment: ""),
                image: UIImage(systemName: "trash"),
                attributes: .destructive
            ) { _ in
                AnalyticsService.shared.sendClick(screen: .main, item: .delete)
                self?.deleteTracker(tracker)
            }

            return UIMenu(children: [editAction, deleteAction])
        }
    }
}

extension TrackersViewController: TrackerCreationDelegate {
    func didCreateTracker(_ tracker: Tracker, categoryHeader: String) {
        do {
            try trackerStore.addTracker(tracker, categoryHeader: categoryHeader)
        } catch {
            print("Failed to save tracker: \(error)")
        }
    }

    func didUpdateTracker(_ tracker: Tracker, categoryHeader: String) {
        do {
            try trackerStore.updateTracker(tracker, categoryHeader: categoryHeader)
        } catch {
            print("Failed to update tracker: \(error)")
        }
    }
}
