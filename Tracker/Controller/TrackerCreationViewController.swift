import UIKit

protocol TrackerCreationDelegate: AnyObject {
    func didCreateTracker(_ tracker: Tracker, categoryHeader: String)
    func didUpdateTracker(_ tracker: Tracker, categoryHeader: String)
}

final class TrackerCreationViewController: UIViewController {

    weak var delegate: TrackerCreationDelegate?

    private let categoryStore: TrackerCategoryStore
    private let trackerToEdit: Tracker?

    private let emojis: [String] = ["😀", "😻", "🌺", "🐶", "❤️", "😱", "😇", "😡", "🥶", "🤔", "🙌", "🍔", "🥦", "🏓", "🥇", "🎸", "🏝", "😪"]
    private let colors: [String] = [
        "Color1", "Color2", "Color3", "Color4", "Color5", "Color6",
        "Color7", "Color8", "Color9", "Color10", "Color11", "Color12",
        "Color13", "Color14", "Color15", "Color16", "Color17", "Color18"
    ]

    private var selectedEmoji: String? {
        didSet { collectionView.reloadData() }
    }
    private var selectedColor: String? {
        didSet { collectionView.reloadData() }
    }
    private var selectedSchedule: [Weekday] = []
    private var selectedCategory: String?

    private let nameTextField: UITextField = {
        let tf = UITextField()
        tf.translatesAutoresizingMaskIntoConstraints = false
        tf.attributedPlaceholder = NSAttributedString(
            string: NSLocalizedString("tracker.name.placeholder", comment: ""),
            attributes: [.foregroundColor: UIColor.ypGray]
        )
        tf.backgroundColor = .ypBackground
        tf.layer.cornerRadius = 16
        tf.leftView = UIView(frame: CGRect(x: 0, y: 0, width: 16, height: 0))
        tf.leftViewMode = .always
        tf.clearButtonMode = .whileEditing
        return tf
    }()

    private let limitLabel: UILabel = {
        let l = UILabel()
        l.translatesAutoresizingMaskIntoConstraints = false
        l.text = NSLocalizedString("tracker.limit", comment: "")
        l.font = .systemFont(ofSize: 12, weight: .regular)
        l.textColor = .systemRed
        l.textAlignment = .center
        l.isHidden = true
        return l
    }()

    private let tableView: UITableView = {
        let tv = UITableView()
        tv.translatesAutoresizingMaskIntoConstraints = false
        tv.layer.cornerRadius = 16
        tv.isScrollEnabled = false
        tv.separatorInset = UIEdgeInsets(top: 0, left: 16, bottom: 0, right: 16)
        tv.backgroundColor = .ypBackground
        tv.tableFooterView = UIView()
        return tv
    }()

    private lazy var collectionView: UICollectionView = {
        let layout = UICollectionViewFlowLayout()
        layout.minimumInteritemSpacing = 5
        layout.minimumLineSpacing = 5
        layout.sectionInset = UIEdgeInsets(top: 24, left: 0, bottom: 24, right: 0)

        let cv = UICollectionView(frame: .zero, collectionViewLayout: layout)
        cv.translatesAutoresizingMaskIntoConstraints = false
        cv.backgroundColor = .clear
        cv.delegate = self
        cv.dataSource = self
        cv.register(EmojiCell.self, forCellWithReuseIdentifier: EmojiCell.id)
        cv.register(ColorCell.self, forCellWithReuseIdentifier: ColorCell.id)
        cv.register(
            SectionHeaderView.self,
            forSupplementaryViewOfKind: UICollectionView.elementKindSectionHeader,
            withReuseIdentifier: SectionHeaderView.id
        )
        return cv
    }()

    private let cancelButton: UIButton = {
        let b = UIButton(type: .system)
        b.translatesAutoresizingMaskIntoConstraints = false
        b.setTitle(NSLocalizedString("tracker.cancel", comment: ""), for: .normal)
        b.setTitleColor(.systemRed, for: .normal)
        b.layer.borderWidth = 1
        b.layer.borderColor = UIColor.systemRed.cgColor
        b.layer.cornerRadius = 16
        return b
    }()

    private let createButton: UIButton = {
        let b = UIButton(type: .system)
        b.translatesAutoresizingMaskIntoConstraints = false
        b.setTitle(NSLocalizedString("tracker.create", comment: ""), for: .normal)
        b.setTitleColor(.ypBlack, for: .normal)
        b.backgroundColor = .ypGray
        b.layer.cornerRadius = 16
        b.isEnabled = false
        return b
    }()

    init(categoryStore: TrackerCategoryStore, trackerToEdit: Tracker? = nil) {
        self.categoryStore = categoryStore
        self.trackerToEdit = trackerToEdit
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .ypWhite
        setupNavBar()
        setupUI()
        setupConstraints()
        setupActions()
        setupKeyboardDismiss()
        tableView.dataSource = self
        tableView.delegate = self
        nameTextField.delegate = self

        if let tracker = trackerToEdit {
            nameTextField.text = tracker.name
            selectedEmoji = tracker.emoji
            selectedColor = tracker.colorName
            selectedSchedule = tracker.schedule
            updateCreateButtonState()
        }
    }

    private func setupNavBar() {
        navigationItem.title = trackerToEdit == nil
            ? NSLocalizedString("tracker.new.title", comment: "")
            : NSLocalizedString("tracker.edit.title", comment: "")
    }

    private func setupUI() {
        view.addSubview(nameTextField)
        view.addSubview(limitLabel)
        view.addSubview(tableView)
        view.addSubview(collectionView)
        view.addSubview(cancelButton)
        view.addSubview(createButton)
    }

    private func setupConstraints() {
        NSLayoutConstraint.activate([
            nameTextField.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 24),
            nameTextField.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            nameTextField.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
            nameTextField.heightAnchor.constraint(equalToConstant: 75),

            limitLabel.topAnchor.constraint(equalTo: nameTextField.bottomAnchor, constant: 8),
            limitLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            limitLabel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),

            tableView.topAnchor.constraint(equalTo: limitLabel.bottomAnchor, constant: 8),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
            tableView.heightAnchor.constraint(equalToConstant: 150),

            collectionView.topAnchor.constraint(equalTo: tableView.bottomAnchor, constant: 24),
            collectionView.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            collectionView.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
            collectionView.bottomAnchor.constraint(equalTo: cancelButton.topAnchor, constant: -24),

            cancelButton.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            cancelButton.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -16),
            cancelButton.heightAnchor.constraint(equalToConstant: 60),
            cancelButton.widthAnchor.constraint(equalTo: view.widthAnchor, multiplier: 0.42),

            createButton.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20),
            createButton.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -16),
            createButton.heightAnchor.constraint(equalToConstant: 60),
            createButton.widthAnchor.constraint(equalTo: view.widthAnchor, multiplier: 0.42)
        ])
    }

    private func setupActions() {
        nameTextField.addAction(UIAction { [weak self] _ in
            self?.updateCreateButtonState()
            self?.limitLabel.isHidden = true
        }, for: .editingChanged)

        cancelButton.addAction(UIAction { [weak self] _ in
            self?.dismiss(animated: true)
        }, for: .touchUpInside)

        createButton.addAction(UIAction { [weak self] _ in
            self?.createTracker()
        }, for: .touchUpInside)
    }

    private func updateCreateButtonState() {
        let hasName = !(nameTextField.text?.isEmpty ?? true)
        createButton.isEnabled = hasName && selectedEmoji != nil && selectedColor != nil
        createButton.backgroundColor = createButton.isEnabled ? .ypBlack : .ypGray
    }

    private func openSchedule() {
        let vc = ScheduleViewController()
        vc.selectedDays = selectedSchedule
        vc.delegate = self
        let nav = UINavigationController(rootViewController: vc)
        present(nav, animated: true)
    }

    private func openCategories() {
        let vc = CategoriesViewController(store: categoryStore)
        vc.delegate = self
        let nav = UINavigationController(rootViewController: vc)
        present(nav, animated: true)
    }

    private func createTracker() {
        guard let name = nameTextField.text, !name.isEmpty,
              let emoji = selectedEmoji, let color = selectedColor else { return }

        let tracker = Tracker(
            id: trackerToEdit?.id ?? UUID(),
            name: name,
            colorName: color,
            emoji: emoji,
            schedule: selectedSchedule
        )

        if trackerToEdit != nil {
            delegate?.didUpdateTracker(tracker, categoryHeader: selectedCategory ?? "Мои трекеры")
        } else {
            delegate?.didCreateTracker(tracker, categoryHeader: selectedCategory ?? "Мои трекеры")
        }
        dismiss(animated: true)
    }

    private func setupKeyboardDismiss() {
        let tap = UITapGestureRecognizer(target: self, action: #selector(dismissKeyboard))
        tap.cancelsTouchesInView = false
        view.addGestureRecognizer(tap)
    }

    @objc private func dismissKeyboard() {
        view.endEditing(true)
    }
}

extension TrackerCreationViewController: UITextFieldDelegate {
    func textField(_ textField: UITextField, shouldChangeCharactersIn range: NSRange, replacementString string: String) -> Bool {
        guard let currentText = textField.text else { return true }
        let newLength = currentText.count + string.count - range.length

        if newLength > 38 {
            limitLabel.isHidden = false
            return false
        }

        limitLabel.isHidden = true
        return true
    }
}

extension TrackerCreationViewController: UITableViewDataSource, UITableViewDelegate {

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return 2
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = UITableViewCell(style: .subtitle, reuseIdentifier: nil)
        cell.backgroundColor = .clear
        cell.accessoryType = .disclosureIndicator
        cell.selectionStyle = .none

        if indexPath.row == 0 {
            cell.textLabel?.text = NSLocalizedString("tracker.category", comment: "")
            if let selectedCategory {
                cell.detailTextLabel?.text = selectedCategory
                cell.detailTextLabel?.textColor = .systemGray
                cell.detailTextLabel?.font = .systemFont(ofSize: 14)
            }
        } else {
            cell.textLabel?.text = NSLocalizedString("tracker.schedule", comment: "")
            if !selectedSchedule.isEmpty {
                if selectedSchedule.count == Weekday.allCases.count {
                    cell.detailTextLabel?.text = NSLocalizedString("tracker.everyday", comment: "")
                } else {
                    cell.detailTextLabel?.text = selectedSchedule.map { $0.shortName }.joined(separator: ", ")
                }
                cell.detailTextLabel?.textColor = .systemGray
                cell.detailTextLabel?.font = .systemFont(ofSize: 14)
            }
        }

        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)

        if indexPath.row == 0 {
            openCategories()
        } else {
            openSchedule()
        }
    }

    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        return 75
    }
}

extension TrackerCreationViewController: UICollectionViewDataSource, UICollectionViewDelegateFlowLayout {

    func numberOfSections(in collectionView: UICollectionView) -> Int {
        return 2
    }

    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        return section == 0 ? emojis.count : colors.count
    }

    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        if indexPath.section == 0 {
            guard let cell = collectionView.dequeueReusableCell(withReuseIdentifier: EmojiCell.id, for: indexPath) as? EmojiCell else {
                return UICollectionViewCell()
            }
            let emoji = emojis[indexPath.item]
            cell.configure(emoji: emoji, isSelected: emoji == selectedEmoji)
            return cell
        } else {
            guard let cell = collectionView.dequeueReusableCell(withReuseIdentifier: ColorCell.id, for: indexPath) as? ColorCell else {
                return UICollectionViewCell()
            }
            let colorName = colors[indexPath.item]
            cell.configure(color: UIColor(named: colorName) ?? .ypBlue, isSelected: colorName == selectedColor)
            return cell
        }
    }

    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        if indexPath.section == 0 {
            selectedEmoji = emojis[indexPath.item]
        } else {
            selectedColor = colors[indexPath.item]
        }
        updateCreateButtonState()
    }

    func collectionView(_ collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout, sizeForItemAt indexPath: IndexPath) -> CGSize {
        let width = (collectionView.bounds.width - 5 * 5) / 6
        return CGSize(width: width, height: width)
    }

    func collectionView(_ collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout, referenceSizeForHeaderInSection section: Int) -> CGSize {
        return CGSize(width: collectionView.bounds.width, height: 24)
    }

    func collectionView(
        _ collectionView: UICollectionView,
        viewForSupplementaryElementOfKind kind: String,
        at indexPath: IndexPath
    ) -> UICollectionReusableView {
        guard kind == UICollectionView.elementKindSectionHeader,
              let header = collectionView.dequeueReusableSupplementaryView(
                ofKind: kind,
                withReuseIdentifier: SectionHeaderView.id,
                for: indexPath
              ) as? SectionHeaderView else {
            return UICollectionReusableView()
        }
        header.configure(title: indexPath.section == 0 ? "Emoji" : NSLocalizedString("tracker.color", comment: ""))
        return header
    }
}

extension TrackerCreationViewController: ScheduleViewControllerDelegate {
    func didSelectSchedule(_ days: [Weekday]) {
        selectedSchedule = days
        tableView.reloadData()
        updateCreateButtonState()
    }
}

extension TrackerCreationViewController: CategoriesViewControllerDelegate {
    func didSelectCategory(_ header: String) {
        selectedCategory = header
        tableView.reloadData()
    }
}
