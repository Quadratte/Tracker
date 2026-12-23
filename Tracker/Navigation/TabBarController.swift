import UIKit

final class TabBarController: UITabBarController {

    private let persistence: PersistenceController

    init(persistence: PersistenceController) {
        self.persistence = persistence
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        setupTabBar()
    }

    private func setupTabBar() {
        let trackerVC = TrackersViewController(persistence: persistence)
        let statisticsVC = StatisticsViewController(persistence: persistence)

        trackerVC.tabBarItem = UITabBarItem(
            title: NSLocalizedString("tab.trackers", comment: ""),
            image: UIImage(systemName: "record.circle"),
            tag: 0
        )

        statisticsVC.tabBarItem = UITabBarItem(
            title: NSLocalizedString("tab.statistics", comment: ""),
            image: UIImage(systemName: "hare"),
            tag: 1
        )

        let trackerNC = NavigationController(rootViewController: trackerVC)
        let statisticsNC = NavigationController(rootViewController: statisticsVC)

        setViewControllers([trackerNC, statisticsNC], animated: true)
    }
}
