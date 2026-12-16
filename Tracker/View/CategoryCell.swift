import UIKit

final class CategoryCell: UITableViewCell {

    static let id = String(describing: CategoryCell.self)

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        setupUI()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func setupUI() {
        backgroundColor = .ypBackground
        accessoryType = .disclosureIndicator
        selectionStyle = .none
        textLabel?.font = .systemFont(ofSize: 17, weight: .regular)
        textLabel?.textColor = .ypBlack
    }

    func configure(with category: TrackerCategory) {
        textLabel?.text = category.header
    }
}
