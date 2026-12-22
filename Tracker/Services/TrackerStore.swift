import CoreData

final class TrackerStore: NSObject {

    private let context: NSManagedObjectContext
    private var fetchedResultsController: NSFetchedResultsController<TrackerCoreData>!

    var onChanges: (() -> Void)?

    init(context: NSManagedObjectContext) {
        self.context = context
        super.init()
        setupFRC()
    }

    private func setupFRC() {
        let request: NSFetchRequest<TrackerCoreData> = TrackerCoreData.fetchRequest()
        request.sortDescriptors = [NSSortDescriptor(key: "name", ascending: true)]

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
            print("TrackerStore FRC fetch error: \(error)")
        }
    }

    var numberOfTrackers: Int {
        fetchedResultsController.fetchedObjects?.count ?? 0
    }

    func tracker(at indexPath: IndexPath) -> Tracker? {
        let cd = fetchedResultsController.object(at: indexPath)
        return mapToDomain(cd)
    }

    func addTracker(_ tracker: Tracker, categoryHeader: String) throws {
        let category = try fetchOrCreateCategory(header: categoryHeader)

        let trackerCD = TrackerCoreData(context: context)
        trackerCD.id = tracker.id
        trackerCD.name = tracker.name
        trackerCD.colorName = tracker.colorName
        trackerCD.emoji = tracker.emoji
        trackerCD.schedule = try? NSKeyedArchiver.archivedData(
            withRootObject: tracker.schedule.map { $0.rawValue },
            requiringSecureCoding: false
        )
        trackerCD.category = category

        try saveIfNeeded()
    }

    func updateTracker(_ tracker: Tracker, categoryHeader: String) throws {
        let request: NSFetchRequest<TrackerCoreData> = TrackerCoreData.fetchRequest()
        request.predicate = NSPredicate(format: "id == %@", tracker.id as CVarArg)
        request.fetchLimit = 1

        guard let trackerCD = try context.fetch(request).first else { return }

        trackerCD.name = tracker.name
        trackerCD.colorName = tracker.colorName
        trackerCD.emoji = tracker.emoji
        trackerCD.schedule = try? NSKeyedArchiver.archivedData(
            withRootObject: tracker.schedule.map { $0.rawValue },
            requiringSecureCoding: false
        )

        if trackerCD.category?.header != categoryHeader {
            trackerCD.category = try fetchOrCreateCategory(header: categoryHeader)
        }

        try saveIfNeeded()
    }

    func deleteTracker(id: UUID) throws {
        let request: NSFetchRequest<TrackerCoreData> = TrackerCoreData.fetchRequest()
        request.predicate = NSPredicate(format: "id == %@", id as CVarArg)
        request.fetchLimit = 1

        guard let trackerCD = try context.fetch(request).first else { return }
        context.delete(trackerCD)

        let recordRequest: NSFetchRequest<TrackerRecordCoreData> = TrackerRecordCoreData.fetchRequest()
        recordRequest.predicate = NSPredicate(format: "id == %@", id as CVarArg)
        let records = try context.fetch(recordRequest)
        records.forEach { context.delete($0) }

        try saveIfNeeded()
    }

    private func fetchOrCreateCategory(header: String) throws -> TrackerCategoryCoreData {
        let request: NSFetchRequest<TrackerCategoryCoreData> = TrackerCategoryCoreData.fetchRequest()
        request.predicate = NSPredicate(format: "header == %@", header)
        request.fetchLimit = 1
        if let existing = try context.fetch(request).first { return existing }
        let category = TrackerCategoryCoreData(context: context)
        category.header = header
        return category
    }

    private func mapToDomain(_ cd: TrackerCoreData) -> Tracker? {
        guard let id = cd.id, let name = cd.name,
              let colorName = cd.colorName, let emoji = cd.emoji else { return nil }
        let rawSchedule: [Int]
        if let data = cd.schedule,
           let decoded = try? NSKeyedUnarchiver.unarchivedObject(
               ofClasses: [NSArray.self, NSNumber.self], from: data
           ) as? [Int] {
            rawSchedule = decoded
        } else {
            rawSchedule = []
        }
        return Tracker(id: id, name: name, colorName: colorName, emoji: emoji,
                       schedule: rawSchedule.compactMap { Weekday(rawValue: $0) })
    }

    private func saveIfNeeded() throws {
        guard context.hasChanges else { return }
        try context.save()
    }
}

extension TrackerStore: NSFetchedResultsControllerDelegate {
    func controllerDidChangeContent(_ controller: NSFetchedResultsController<NSFetchRequestResult>) {
        onChanges?()
    }
}
