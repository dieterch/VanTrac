import Foundation

struct AppEnvironment {
    let apiClient: ApiClient
    let travelRepository: TravelRepository
    let mapRepository: MapRepository
    let manualTravelRepository: ManualTravelRepository

    static func live() -> AppEnvironment {
        let apiClient = ApiClient(baseURL: AppConfig.apiBaseURL, timeout: AppConfig.requestTimeout)
        let cacheStore = TravelCacheStore(coreDataStack: CoreDataStack.shared)
        let travelRepository = TravelRepositoryImpl(api: apiClient)
        let mapRepository = MapRepositoryImpl(api: apiClient, cacheStore: cacheStore)
        let manualTravelRepository = ManualTravelRepositoryImpl(api: apiClient)

        return AppEnvironment(
            apiClient: apiClient,
            travelRepository: travelRepository,
            mapRepository: mapRepository,
            manualTravelRepository: manualTravelRepository
        )
    }
}
