import Foundation

final class CategoriesViewModel {

    var onCategoriesChanged: Binding<[TrackerCategory]>?
    var onError: Binding<String?>?

    private let store: TrackerCategoryStore
    private(set) var categories: [TrackerCategory] = []

    init(store: TrackerCategoryStore) {
        self.store = store
    }

    func loadCategories() {
        do {
            categories = try store.fetchCategories()
            onCategoriesChanged?(categories)
        } catch {
            onError?("Не удалось загрузить категории")
        }
    }

    func addCategory(_ name: String) {
        do {
            try store.addCategory(header: name)
            loadCategories()
        } catch {
            onError?("Не удалось создать категорию")
        }
    }

    func didSelectCategory(at index: Int) -> TrackerCategory? {
        guard index < categories.count else { return nil }
        return categories[index]
    }

    var numberOfCategories: Int {
        categories.count
    }

    func category(at index: Int) -> TrackerCategory? {
        guard index < categories.count else { return nil }
        return categories[index]
    }
}
