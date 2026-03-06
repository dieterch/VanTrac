import Foundation

struct AppEnvironment {
    let apiClient: MobileAPIClient
    let authRepository: AuthRepository
    let travelRepository: TravelRepository
    let mapRepository: MapRepository
    let manualTravelRepository: ManualTravelRepository

    static func live() -> AppEnvironment {
        let tokenStore = KeychainTokenStore()
        let session = MobileAPIClient.makeSession(timeout: AppConfig.requestTimeout)
        let authService = MobileAuthService(baseURL: AppConfig.apiBaseURL, session: session, tokenStore: tokenStore)
        let apiClient = MobileAPIClient(baseURL: AppConfig.apiBaseURL, session: session, authService: authService)
        let authRepository = AuthRepositoryImpl(authService: authService)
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
