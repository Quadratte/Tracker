import CoreData

final class PersistenceController {

    let container: NSPersistentContainer

    var context: NSManagedObjectContext {
        container.viewContext
    }

    init(modelName: String = "Tracker") {
        container = NSPersistentContainer(name: modelName)

        container.loadPersistentStores { _, error in
            if let error = error as NSError? {
                fatalError(
                    "Failed to load Core Data store: \(error), \(error.userInfo)"
                )
            }
        }

        container.viewContext.mergePolicy = NSMergeByPropertyObjectTrumpMergePolicy
        container.viewContext.automaticallyMergesChangesFromParent = true
    }

    func saveContext() throws {
        guard context.hasChanges else { return }
        try context.save()
    }
}
