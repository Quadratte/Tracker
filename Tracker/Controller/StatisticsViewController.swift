import UIKit

final class StatisticsViewController: UIViewController {

    private let recordStore: TrackerRecordStore

    private let titleLabel: UILabel = {
        let l = UILabel()
        l.translatesAutoresizingMaskIntoConstraints = false
        l.text = NSLocalizedString("statistics.title", comment: "")
        l.font = .systemFont(ofSize: 34, weight: .bold)
        l.textColor = .ypBlack
        return l
    }()

    private let completedCard: UIView = {
        let v = UIView()
        v.translatesAutoresizingMaskIntoConstraints = false
        v.backgroundColor = .ypBackground
        v.layer.cornerRadius = 16
        return v
    }()

    private let completedCountLabel: UILabel = {
        let l = UILabel()
        l.translatesAutoresizingMaskIntoConstraints = false
        l.font = .systemFont(ofSize: 34, weight: .bold)
        l.textColor = .ypBlack
        return l
    }()

    private let completedTitleLabel: UILabel = {
        let l = UILabel()
        l.translatesAutoresizingMaskIntoConstraints = false
        l.text = NSLocalizedString("statistics.completed", comment: "")
        l.font = .systemFont(ofSize: 12, weight: .medium)
        l.textColor = .ypBlack
        return l
    }()

    private let emptyImageView: UIImageView = {
        let iv = UIImageView()
        iv.translatesAutoresizingMaskIntoConstraints = false
        iv.image = .ilerror
        iv.contentMode = .scaleAspectFit
        return iv
    }()

    private let emptyLabel: UILabel = {
        let l = UILabel()
        l.translatesAutoresizingMaskIntoConstraints = false
        l.text = NSLocalizedString("statistics.empty", comment: "")
        l.font = .systemFont(ofSize: 12, weight: .medium)
        l.textColor = .ypBlack
        l.textAlignment = .center
        l.numberOfLines = 0
        return l
    }()

    init(persistence: PersistenceController) {
        self.recordStore = TrackerRecordStore(context: persistence.context)
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .ypWhite
        setupUI()
        setupConstraints()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        updateStatistics()
    }

    private func setupUI() {
        view.addSubview(titleLabel)
        view.addSubview(completedCard)
        completedCard.addSubview(completedCountLabel)
        completedCard.addSubview(completedTitleLabel)
        view.addSubview(emptyImageView)
        view.addSubview(emptyLabel)
    }

    private func setupConstraints() {
        NSLayoutConstraint.activate([
            titleLabel.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 24),
            titleLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),

            completedCard.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 24),
            completedCard.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            completedCard.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
            completedCard.heightAnchor.constraint(equalToConstant: 90),

            completedCountLabel.topAnchor.constraint(equalTo: completedCard.topAnchor, constant: 12),
            completedCountLabel.leadingAnchor.constraint(equalTo: completedCard.leadingAnchor, constant: 16),

            completedTitleLabel.topAnchor.constraint(equalTo: completedCountLabel.bottomAnchor, constant: 4),
            completedTitleLabel.leadingAnchor.constraint(equalTo: completedCard.leadingAnchor, constant: 16),

            emptyImageView.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            emptyImageView.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            emptyImageView.heightAnchor.constraint(equalToConstant: 80),
            emptyImageView.widthAnchor.constraint(equalToConstant: 80),

            emptyLabel.topAnchor.constraint(equalTo: emptyImageView.bottomAnchor, constant: 8),
            emptyLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            emptyLabel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16)
        ])
    }

    private func updateStatistics() {
        do {
            let records = try recordStore.fetchRecords()
            let count = records.count
            completedCountLabel.text = "\(count)"
            let isEmpty = count == 0
            completedCard.isHidden = isEmpty
            emptyImageView.isHidden = !isEmpty
            emptyLabel.isHidden = !isEmpty
        } catch {
            print("Statistics load error: \(error)")
        }
    }
}
