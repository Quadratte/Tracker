import XCTest
import SnapshotTesting
@testable import Tracker

final class TrackersSnapshotTests: XCTestCase {

    override func setUp() {
        super.setUp()
        UserDefaultsService.shared.hasSeenOnboarding = true
    }

    func testTrackersLight() {
        let persistence = PersistenceController()
        let trackerVC = TrackersViewController(persistence: persistence)
        let nav = UINavigationController(rootViewController: trackerVC)
        let tabBar = TabBarController(persistence: persistence)
        tabBar.setViewControllers([nav], animated: false)

        assertSnapshot(
            of: tabBar,
            as: .image(on: .iPhone13),
            named: "trackers_light"
        )
    }

    func testTrackersDark() {
        let persistence = PersistenceController(inMemory: true)
        let trackerVC = TrackersViewController(persistence: persistence)
        let nav = UINavigationController(rootViewController: trackerVC)
        let tabBar = TabBarController(persistence: persistence)
        tabBar.setViewControllers([nav], animated: false)

        let window = UIWindow(frame: UIScreen.main.bounds)
        window.rootViewController = tabBar
        window.makeKeyAndVisible()

        assertSnapshot(
            of: tabBar,
            as: .image(
                on: .iPhone13,
                traits: .init(userInterfaceStyle: .dark)
            ),
            named: "trackers_dark"
        )
    }
}
