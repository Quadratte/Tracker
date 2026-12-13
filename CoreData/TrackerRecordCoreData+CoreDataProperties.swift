public import Foundation
public import CoreData


public typealias TrackerRecordCoreDataCoreDataPropertiesSet = NSSet

extension TrackerRecordCoreData {

    @nonobjc public class func fetchRequest() -> NSFetchRequest<TrackerRecordCoreData> {
        return NSFetchRequest<TrackerRecordCoreData>(entityName: "TrackerRecordCoreData")
    }

    @NSManaged nonisolated public var date: Date?
    @NSManaged nonisolated public var id: UUID?

}

extension TrackerRecordCoreData : Identifiable {

}
