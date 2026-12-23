import UIKit

final class FiltersViewController: UIViewController {

    private let viewModel = FiltersViewModel()
    private var onFilterSelected: ((TrackerFilter) -> Void)?

    private let tableView: UITableView = {
        let tv = UITableView()
        tv.translatesAutoresizingMaskIntoConstraints = false
        tv.layer.cornerRadius = 16
        tv.separatorInset = UIEdgeInsets(top: 0, left: 16, bottom: 0, right: 16)
        tv.isScrollEnabled = false
        return tv
    }()

    init(onFilterSelected: @escaping (TrackerFilter) -> Void) {
        self.onFilterSelected = onFilterSelected
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .ypWhite
        navigationItem.title = NSLocalizedString("filter.title", comment: "")
        setupUI()
        setupConstraints()
        tableView.dataSource = self
        tableView.delegate = self
        tableView.register(FiltersCell.self, forCellReuseIdentifier: FiltersCell.id)
        bind()
    }

    private func setupUI() {
        view.addSubview(tableView)
    }

    private func setupConstraints() {
        NSLayoutConstraint.activate([
            tableView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 24),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
            tableView.heightAnchor.constraint(equalToConstant: CGFloat(viewModel.numberOfFilters) * 75)
        ])
    }

    private func bind() {
        viewModel.onFilterSelected = { [weak self] filter in
            self?.onFilterSelected?(filter)
            self?.dismiss(animated: true)
        }
    }
}

extension FiltersViewController: UITableViewDataSource, UITableViewDelegate {

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        viewModel.numberOfFilters
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = tableView.dequeueReusableCell(withIdentifier: FiltersCell.id, for: indexPath) as? FiltersCell,
              let filter = viewModel.filter(at: indexPath.row) else {
            return UITableViewCell()
        }
        cell.configure(title: filter.title, isSelected: viewModel.isSelected(at: indexPath.row))
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        viewModel.didSelectFilter(at: indexPath.row)
    }

    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        75
    }
}
