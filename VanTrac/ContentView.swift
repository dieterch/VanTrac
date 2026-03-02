//
//  ContentView.swift
//  VanTrac
//
//  Created by Dieter Chvatal on 28.02.26.
//

import SwiftUI

struct ContentView: View {
    private let env = AppEnvironment.live()
    @State private var navPath: [Route] = []

    enum Route: Hashable {
        case map(TravelSelection)
        case manualTravels
    }

    var body: some View {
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
    }
}

#Preview {
    ContentView()
}
