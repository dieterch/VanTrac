import Foundation
import CoreData

final class CoreDataStack {
    static let shared = CoreDataStack()

    let container: NSPersistentContainer

    init(inMemory: Bool = false) {
        let model = Self.makeManagedObjectModel()
        container = NSPersistentContainer(name: "VanTracModel", managedObjectModel: model)

        let description = NSPersistentStoreDescription()
        if inMemory {
            description.url = URL(fileURLWithPath: "/dev/null")
        } else {
            description.url = Self.persistentStoreURL()
            description.type = NSSQLiteStoreType
            description.shouldMigrateStoreAutomatically = true
            description.shouldInferMappingModelAutomatically = true
        }
        container.persistentStoreDescriptions = [description]

        var loadError: Error?
        container.loadPersistentStores { _, error in
            loadError = error
        }

        if let loadError {
            fatalError("Failed to load Core Data store: \(loadError.localizedDescription)")
        }

        container.viewContext.mergePolicy = NSMergeByPropertyObjectTrumpMergePolicy
        container.viewContext.automaticallyMergesChangesFromParent = true
    }

    private static func persistentStoreURL() -> URL {
        let fileManager = FileManager.default
        let appSupportURL = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first ?? fileManager.temporaryDirectory
        if !fileManager.fileExists(atPath: appSupportURL.path) {
            try? fileManager.createDirectory(at: appSupportURL, withIntermediateDirectories: true)
        }
        return appSupportURL.appendingPathComponent("VanTrac.sqlite")
    }

    private static func makeManagedObjectModel() -> NSManagedObjectModel {
        let model = NSManagedObjectModel()

        let entity = NSEntityDescription()
        entity.name = "CachedTravelSnapshotEntity"
        entity.managedObjectClassName = NSStringFromClass(NSManagedObject.self)

        let cacheKeyAttribute = NSAttributeDescription()
        cacheKeyAttribute.name = "cacheKey"
        cacheKeyAttribute.attributeType = .stringAttributeType
        cacheKeyAttribute.isOptional = false

        let payloadAttribute = NSAttributeDescription()
        payloadAttribute.name = "payload"
        payloadAttribute.attributeType = .binaryDataAttributeType
        payloadAttribute.isOptional = false

        let fetchedAtAttribute = NSAttributeDescription()
        fetchedAtAttribute.name = "fetchedAt"
        fetchedAtAttribute.attributeType = .dateAttributeType
        fetchedAtAttribute.isOptional = false

        entity.properties = [cacheKeyAttribute, payloadAttribute, fetchedAtAttribute]
        model.entities = [entity]

        return model
    }
}
