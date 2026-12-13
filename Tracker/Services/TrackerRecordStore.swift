import CoreData

final class TrackerRecordStore: NSObject {

    private let context: NSManagedObjectContext
    private var fetchedResultsController: NSFetchedResultsController<TrackerRecordCoreData>!

    var onChanges: (() -> Void)?

    init(context: NSManagedObjectContext) {
        self.context = context
        super.init()
        setupFRC()
    }

    private func setupFRC() {
        let request: NSFetchRequest<TrackerRecordCoreData> = TrackerRecordCoreData.fetchRequest()
        request.sortDescriptors = [NSSortDescriptor(key: "date", ascending: true)]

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
            print("TrackerRecordStore FRC error: \(error)")
        }
    }

    func addRecord(_ record: TrackerRecord) throws {
        let recordCD = TrackerRecordCoreData(context: context)
        recordCD.id = record.id
        recordCD.date = record.date
        try saveIfNeeded()
    }

    func removeRecord(trackerId: UUID, date: Date) throws {
        let request: NSFetchRequest<TrackerRecordCoreData> = TrackerRecordCoreData.fetchRequest()
        let startOfDay = Calendar.current.startOfDay(for: date)
        let endOfDay = Calendar.current.date(byAdding: .day, value: 1, to: startOfDay)!
        request.predicate = NSPredicate(
            format: "id == %@ AND date >= %@ AND date < %@",
            trackerId as CVarArg, startOfDay as NSDate, endOfDay as NSDate
        )
        let records = try context.fetch(request)
        records.forEach { context.delete($0) }
        try saveIfNeeded()
    }

    func fetchRecords() throws -> [TrackerRecord] {
        guard let objects = fetchedResultsController.fetchedObjects else { return [] }
        return objects.compactMap { cd in
            guard let id = cd.id, let date = cd.date else { return nil }
            return TrackerRecord(date: date, id: id)
        }
    }

    private func saveIfNeeded() throws {
        guard context.hasChanges else { return }
        try context.save()
    }
}

extension TrackerRecordStore: NSFetchedResultsControllerDelegate {
    func controllerDidChangeContent(_ controller: NSFetchedResultsController<NSFetchRequestResult>) {
        onChanges?()
    }
}
