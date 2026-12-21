import UIKit

final class TrackersViewController: UIViewController {

    private let trackerStore: TrackerStore
    private let categoryStore: TrackerCategoryStore
    private let recordStore: TrackerRecordStore

    private var categories: [TrackerCategory] = []
    private var completedTrackers: Set<TrackerRecord> = []
    private var currentDate: Date = Date()

    private var visibleTrackers: [Tracker] {
        let weekday = Calendar.current.component(.weekday, from: currentDate)
        return categories.flatMap { $0.trackers }.filter { tracker in
            tracker.schedule.isEmpty || tracker.schedule.contains { $0.calendarWeekday == weekday }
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
        lbl.text = "Что будем отслеживать?"
        lbl.font = .systemFont(ofSize: 12, weight: .medium)
        lbl.numberOfLines = 0
        lbl.textAlignment = .center
        return lbl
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
    }

    private func setupCollection() {
        collectionView.dataSource = self
        collectionView.delegate = self
        collectionView.register(TrackerCell.self, forCellWithReuseIdentifier: TrackerCell.id)
        collectionView.backgroundColor = .clear
    }

    private func setupNavBar() {
        navigationController?.navigationBar.prefersLargeTitles = true
        navigationItem.title = "Трекеры"

        let leftButton = UIBarButtonItem(
            image: UIImage(systemName: "plus"),
            primaryAction: UIAction { [weak self] _ in
                AnalyticsService.shared.sendClick(screen: .main, item: .addTrack)
                self?.addTracker()
            })
        navigationItem.leftBarButtonItem = leftButton

        let rightButton = UIBarButtonItem(customView: datePicker)
        navigationItem.rightBarButtonItem = rightButton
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
            stubLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor)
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
        let isEmpty = visibleTrackers.isEmpty
        stubImage.isHidden = !isEmpty
        stubLabel.isHidden = !isEmpty
        collectionView.isHidden = isEmpty
        collectionView.reloadData()
    }

    private func addTracker() {
        let vc = TrackerCreationViewController(categoryStore: categoryStore)
        vc.delegate = self
        let nav = UINavigationController(rootViewController: vc)
        present(nav, animated: true)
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
}

extension TrackersViewController: TrackerCreationDelegate {
    func didCreateTracker(_ tracker: Tracker, categoryHeader: String) {
        do {
            try trackerStore.addTracker(tracker, categoryHeader: categoryHeader)
        } catch {
            print("Failed to save tracker: \(error)")
        }
    }
}
