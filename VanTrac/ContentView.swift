//
//  ContentView.swift
//  VanTrac
//
//  Created by Dieter Chvatal on 28.02.26.
//

import SwiftUI
import Combine

struct ContentView: View {
    private let env = AppEnvironment.live()
    @State private var navPath: [Route] = []
    @State private var isAuthenticated = false

    enum Route: Hashable {
        case map(TravelSelection)
        case manualTravels
    }

    var body: some View {
        Group {
            if isAuthenticated {
                NavigationStack(path: $navPath) {
                    TravelsView(
                        viewModel: TravelsViewModel(repository: env.travelRepository)
                    ) { selection in
                        navPath.append(.map(selection))
                    }
                    .toolbar {
                        ToolbarItem(placement: .topBarTrailing) {
                            Button("Manual") {
                                navPath.append(.manualTravels)
                            }
                        }
                        ToolbarItem(placement: .topBarLeading) {
                            Button("Logout") {
                                Task {
                                    await env.authRepository.logout()
                                    navPath = []
                                    isAuthenticated = false
                                }
                            }
                        }
                    }
                    .navigationDestination(for: Route.self) { route in
                        switch route {
                        case .map(let selection):
                            MapViewScreen(
                                viewModel: MapViewModel(repository: env.mapRepository),
                                selection: selection
                            )
                        case .manualTravels:
                            ManualTravelListView(
                                viewModel: ManualTravelViewModel(repository: env.manualTravelRepository)
                            )
                        }
                    }
                }
            } else {
                LoginView(
                    viewModel: LoginViewModel(repository: env.authRepository),
                    onLoginSuccess: { isAuthenticated = true }
                )
            }
        }
        .task {
            isAuthenticated = await env.authRepository.hasStoredSession()
        }
        .onReceive(NotificationCenter.default.publisher(for: Notification.Name("ApiClientUnauthorized"))) { _ in
            Task {
                await env.authRepository.logout()
                navPath = []
                isAuthenticated = false
            }
        }
    }
}

#Preview {
    ContentView()
}
