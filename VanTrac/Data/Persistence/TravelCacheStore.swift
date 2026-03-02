import Foundation
import CoreData

@MainActor
final class TravelCacheStore {
    private enum Storage {
        static let entityName = "CachedTravelSnapshotEntity"
        static let cacheKey = "cacheKey"
        static let payload = "payload"
        static let fetchedAt = "fetchedAt"
    }

    private enum CacheStoreError: Error {
        case entityMissing
    }

    private let context: NSManagedObjectContext
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    init(coreDataStack: CoreDataStack) {
        self.context = coreDataStack.container.newBackgroundContext()
        self.context.mergePolicy = NSMergeByPropertyObjectTrumpMergePolicy
        self.context.automaticallyMergesChangesFromParent = true
        self.decoder.dateDecodingStrategy = .iso8601
        self.encoder.dateEncodingStrategy = .iso8601
    }

    func save(mapData: MapData, key: String) async {
        do {
            try await context.perform {
                let request = NSFetchRequest<NSManagedObject>(entityName: Storage.entityName)
                request.fetchLimit = 1
                request.predicate = NSPredicate(format: "%K == %@", Storage.cacheKey, key)

                let object: NSManagedObject
                if let existing = try self.context.fetch(request).first {
                    object = existing
                } else {
                    guard let entity = NSEntityDescription.entity(forEntityName: Storage.entityName, in: self.context) else {
                        throw CacheStoreError.entityMissing
                    }
                    object = NSManagedObject(entity: entity, insertInto: self.context)
                }

                object.setValue(key, forKey: Storage.cacheKey)
                object.setValue(try self.encoder.encode(mapData), forKey: Storage.payload)
                object.setValue(Date(), forKey: Storage.fetchedAt)

                if self.context.hasChanges {
                    try self.context.save()
                }
            }
        } catch {
            // Keep cache errors non-fatal to avoid blocking online map flow.
        }
    }

    func load(key: String) async -> CachedTravelSnapshot? {
        do {
            return try await context.perform {
                let request = NSFetchRequest<NSManagedObject>(entityName: Storage.entityName)
                request.fetchLimit = 1
                request.predicate = NSPredicate(format: "%K == %@", Storage.cacheKey, key)

                guard
                    let object = try self.context.fetch(request).first,
                    let cacheKey = object.value(forKey: Storage.cacheKey) as? String,
                    let payload = object.value(forKey: Storage.payload) as? Data,
                    let fetchedAt = object.value(forKey: Storage.fetchedAt) as? Date
                else {
                    return nil
                }

                let mapData = try self.decoder.decode(MapData.self, from: payload)
                return CachedTravelSnapshot(cacheKey: cacheKey, mapData: mapData, fetchedAt: fetchedAt)
            }
        } catch {
            return nil
        }
    }
}
