import UIKit

protocol CategoriesViewControllerDelegate: AnyObject {
    func didSelectCategory(_ header: String)
}

final class CategoriesViewController: UIViewController {

    weak var delegate: CategoriesViewControllerDelegate?

    private var viewModel: CategoriesViewModel!

    private let tableView: UITableView = {
        let tv = UITableView()
        tv.translatesAutoresizingMaskIntoConstraints = false
        tv.layer.cornerRadius = 16
        tv.separatorInset = UIEdgeInsets(top: 0, left: 16, bottom: 0, right: 16)
        return tv
    }()

    private let stubImageView: UIImageView = {
        let iv = UIImageView()
        iv.translatesAutoresizingMaskIntoConstraints = false
        iv.image = .ilerror
        iv.contentMode = .scaleAspectFit
        return iv
    }()

    private let stubLabel: UILabel = {
        let l = UILabel()
        l.translatesAutoresizingMaskIntoConstraints = false
        l.text = NSLocalizedString("category.empty", comment: "")
        l.font = .systemFont(ofSize: 12, weight: .medium)
        l.textColor = .ypBlack
        l.textAlignment = .center
        l.numberOfLines = 0
        return l
    }()

    init(store: TrackerCategoryStore) {
        self.viewModel = CategoriesViewModel(store: store)
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .ypWhite
        navigationItem.title = NSLocalizedString("category.title", comment: "")
        setupUI()
        setupConstraints()
        tableView.dataSource = self
        tableView.delegate = self
        tableView.register(CategoryCell.self, forCellReuseIdentifier: CategoryCell.id)
        bind()
        setupAddButton()
        viewModel.loadCategories()
    }

    private func setupUI() {
        view.addSubview(tableView)
        view.addSubview(stubImageView)
        view.addSubview(stubLabel)
    }

    private func setupConstraints() {
        NSLayoutConstraint.activate([
            tableView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 24),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
            tableView.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -16),

            stubImageView.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            stubImageView.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            stubImageView.heightAnchor.constraint(equalToConstant: 80),
            stubImageView.widthAnchor.constraint(equalToConstant: 80),

            stubLabel.topAnchor.constraint(equalTo: stubImageView.bottomAnchor, constant: 8),
            stubLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            stubLabel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16)
        ])
    }

    private func setupAddButton() {
        let addButton = UIBarButtonItem(
            image: UIImage(systemName: "plus"),
            primaryAction: UIAction { [weak self] _ in
                self?.openCreateCategory()
            }
        )
        navigationItem.rightBarButtonItem = addButton
    }

    private func bind() {
        viewModel.onCategoriesChanged = { [weak self] categories in
            self?.updateUI(with: categories)
        }
        viewModel.onError = { [weak self] message in
            guard let message else { return }
            self?.showError(message)
        }
    }

    private func updateUI(with categories: [TrackerCategory]) {
        let isEmpty = categories.isEmpty
        tableView.isHidden = isEmpty
        stubImageView.isHidden = !isEmpty
        stubLabel.isHidden = !isEmpty
        tableView.reloadData()
    }

    private func openCreateCategory() {
        let vc = CategoryCreateViewController()
        vc.onCreate = { [weak self] name in
            self?.viewModel.addCategory(name)
        }
        let nav = UINavigationController(rootViewController: vc)
        present(nav, animated: true)
    }

    private func showError(_ message: String) {
        let alert = UIAlertController(title: "Ошибка", message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "Ок", style: .default))
        present(alert, animated: true)
    }
}

extension CategoriesViewController: UITableViewDataSource, UITableViewDelegate {

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        viewModel.numberOfCategories
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = tableView.dequeueReusableCell(withIdentifier: CategoryCell.id, for: indexPath) as? CategoryCell,
              let category = viewModel.category(at: indexPath.row) else {
            return UITableViewCell()
        }
        cell.configure(with: category)
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        guard let category = viewModel.didSelectCategory(at: indexPath.row) else { return }
        delegate?.didSelectCategory(category.header)
        dismiss(animated: true)
    }

    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        75
    }
}
