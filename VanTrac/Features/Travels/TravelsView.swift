import SwiftUI

struct TravelsView: View {
    @StateObject private var viewModel: TravelsViewModel

    init(viewModel: TravelsViewModel) {
        _viewModel = StateObject(wrappedValue: viewModel)
    }

    var body: some View {
        List(viewModel.travels) { travel in
            Text(travel.title)
        }
        .task {
            await viewModel.load()
        }
        .navigationTitle("Travels")
    }
}
