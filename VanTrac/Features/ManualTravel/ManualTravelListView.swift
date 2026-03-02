import SwiftUI

struct ManualTravelListView: View {
    @StateObject private var viewModel = ManualTravelViewModel()

    var body: some View {
        List(viewModel.manualTravels) { travel in
            Text(travel.title)
        }
        .task {
            await viewModel.load()
        }
        .navigationTitle("Manual Travels")
    }
}
