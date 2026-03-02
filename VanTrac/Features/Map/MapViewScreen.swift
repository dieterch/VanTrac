import SwiftUI
import MapKit

struct MapViewScreen: View {
    @StateObject private var viewModel: MapViewModel
    let selection: TravelSelection

    init(viewModel: MapViewModel, selection: TravelSelection) {
        _viewModel = StateObject(wrappedValue: viewModel)
        self.selection = selection
    }

    var body: some View {
        Map()
            .task {
                await viewModel.load(selection: selection)
            }
            .navigationTitle("Map")
    }
}
