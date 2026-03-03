import Foundation

struct AppEnvironment {
    let apiClient: ApiClient
    let authRepository: AuthRepository
    let travelRepository: TravelRepository
    let mapRepository: MapRepository
    let manualTravelRepository: ManualTravelRepository

    static func live() -> AppEnvironment {
        let tokenStore = KeychainTokenStore()
        let apiClient = ApiClient(
            baseURL: AppConfig.apiBaseURL,
            timeout: AppConfig.requestTimeout,
            bearerToken: tokenStore.loadToken()
        )
        let authRepository = AuthRepositoryImpl(api: apiClient, tokenStore: tokenStore)
        let cacheStore = TravelCacheStore(coreDataStack: CoreDataStack.shared)
        let travelRepository = TravelRepositoryImpl(api: apiClient)
        let mapRepository = MapRepositoryImpl(api: apiClient, cacheStore: cacheStore)
        let manualTravelRepository = ManualTravelRepositoryImpl(api: apiClient)

        return AppEnvironment(
            apiClient: apiClient,
            authRepository: authRepository,
            travelRepository: travelRepository,
            mapRepository: mapRepository,
            manualTravelRepository: manualTravelRepository
        )
    }
}
