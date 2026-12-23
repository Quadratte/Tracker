import Foundation

enum TrackerFilter: String, CaseIterable {
    case all
    case today
    case completed
    case uncompleted

    var title: String {
        switch self {
        case .all: return NSLocalizedString("filter.all", comment: "")
        case .today: return NSLocalizedString("filter.today", comment: "")
        case .completed: return NSLocalizedString("filter.completed", comment: "")
        case .uncompleted: return NSLocalizedString("filter.uncompleted", comment: "")
        }
    }

    var isActive: Bool {
        switch self {
        case .all, .today: return false
        case .completed, .uncompleted: return true
        }
    }
}
