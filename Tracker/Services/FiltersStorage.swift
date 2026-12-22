import Foundation

final class FiltersStorage {

    static let shared = FiltersStorage()
    private let defaults = UserDefaults.standard

    private init() {}

    private enum Key {
        static let currentFilter = "currentFilter"
    }

    var currentFilter: TrackerFilter {
        get {
            guard let raw = defaults.string(forKey: Key.currentFilter),
                  let filter = TrackerFilter(rawValue: raw) else {
                return .all
            }
            return filter
        }
        set {
            defaults.set(newValue.rawValue, forKey: Key.currentFilter)
        }
    }
}
