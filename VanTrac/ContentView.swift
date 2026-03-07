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
    @Environment(\.openURL) private var openURL

    enum Route: Hashable {
        case map(TravelSelection)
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
                        ToolbarItem(placement: .topBarLeading) {
                            Button("Logout") {
                                Task {
                                    await env.authRepository.logout()
                                    navPath = []
                                    isAuthenticated = false
                                }
                            }
                        }
                        ToolbarItem(placement: .topBarTrailing) {
                            Button("Web") {
                                openURL(AppConfig.apiBaseURL)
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
