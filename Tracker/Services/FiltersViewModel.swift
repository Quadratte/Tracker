import Foundation

final class FiltersViewModel {

    var onFilterSelected: Binding<TrackerFilter>?

    private(set) var filters: [TrackerFilter] = TrackerFilter.allCases
    private(set) var currentFilter: TrackerFilter

    init() {
        self.currentFilter = FiltersStorage.shared.currentFilter
    }

    var numberOfFilters: Int {
        filters.count
    }

    func filter(at index: Int) -> TrackerFilter? {
        guard index < filters.count else { return nil }
        return filters[index]
    }

    func isSelected(at index: Int) -> Bool {
        guard index < filters.count else { return false }
        let filter = filters[index]
        guard filter.isActive else { return false }
        return filter == currentFilter
    }

    func didSelectFilter(at index: Int) {
        guard index < filters.count else { return }
        let filter = filters[index]
        currentFilter = filter
        FiltersStorage.shared.currentFilter = filter
        onFilterSelected?(filter)
    }
}
