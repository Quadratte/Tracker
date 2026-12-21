import XCTest
import SnapshotTesting
@testable import Tracker

final class TrackersSnapshotTests: XCTestCase {

    override func setUp() {
        super.setUp()
        UserDefaultsService.shared.hasSeenOnboarding = true
    }

    override func invokeTest() {
        withSnapshotTesting(record: .all) {
            super.invokeTest()
        }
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
}
