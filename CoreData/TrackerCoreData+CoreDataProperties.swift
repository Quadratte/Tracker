public import Foundation
public import CoreData


public typealias TrackerCoreDataCoreDataPropertiesSet = NSSet

extension TrackerCoreData {

    @nonobjc public class func fetchRequest() -> NSFetchRequest<TrackerCoreData> {
        return NSFetchRequest<TrackerCoreData>(entityName: "TrackerCoreData")
    }

    @NSManaged nonisolated public var colorName: String?
    @NSManaged nonisolated public var emoji: String?
    @NSManaged nonisolated public var id: UUID?
    @NSManaged nonisolated public var name: String?
    @NSManaged nonisolated public var schedule: Data?
    @NSManaged nonisolated public var category: TrackerCategoryCoreData?

}

extension TrackerCoreData : Identifiable {

}
