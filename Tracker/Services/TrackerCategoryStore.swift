import CoreData

final class TrackerCategoryStore: NSObject {

    private let context: NSManagedObjectContext
    private var fetchedResultsController: NSFetchedResultsController<TrackerCategoryCoreData>!

    var onChanges: (() -> Void)?

    init(context: NSManagedObjectContext) {
        self.context = context
        super.init()
        setupFRC()
    }

    private func setupFRC() {
        let request: NSFetchRequest<TrackerCategoryCoreData> = TrackerCategoryCoreData.fetchRequest()
        request.sortDescriptors = [NSSortDescriptor(key: "header", ascending: true)]

        fetchedResultsController = NSFetchedResultsController(
            fetchRequest: request,
            managedObjectContext: context,
            sectionNameKeyPath: nil,
            cacheName: nil
        )
        fetchedResultsController.delegate = self

        do {
            try fetchedResultsController.performFetch()
        } catch {
            print("TrackerCategoryStore FRC error: \(error)")
        }
    }

    func fetchCategories() throws -> [TrackerCategory] {
        guard let objects = fetchedResultsController.fetchedObjects else { return [] }
        return objects.compactMap { cd in
            guard let header = cd.header else { return nil }
            let trackers = (cd.trackers as? Set<TrackerCoreData>) ?? []
            let domainTrackers: [Tracker] = trackers.compactMap { tcd in
                guard let id = tcd.id, let name = tcd.name,
                      let colorName = tcd.colorName, let emoji = tcd.emoji else { return nil }
                let raw: [Int]
                if let data = tcd.schedule,
                   let decoded = try? NSKeyedUnarchiver.unarchivedObject(
                    ofClasses: [NSArray.self, NSNumber.self], from: data
                   ) as? [Int] {
                    raw = decoded
                } else {
                    raw = []
                }
                return Tracker(id: id, name: name, colorName: colorName, emoji: emoji,
                               schedule: raw.compactMap { Weekday(rawValue: $0) })
            }
            return TrackerCategory(header: header, trackers: domainTrackers)
        }
    }

    private func saveIfNeeded() throws {
        guard context.hasChanges else { return }
        try context.save()
    }

    func addCategory(header: String) throws {
        let category = TrackerCategoryCoreData(context: context)
        category.header = header
        try saveIfNeeded()
    }
}

extension TrackerCategoryStore: NSFetchedResultsControllerDelegate {
    func controllerDidChangeContent(_ controller: NSFetchedResultsController<NSFetchRequestResult>) {
        onChanges?()
    }
}
