import SwiftUI
import MapKit

struct ManualTravelListView: View {
    @StateObject private var viewModel: ManualTravelViewModel

    init(viewModel: ManualTravelViewModel) {
        _viewModel = StateObject(wrappedValue: viewModel)
    }

    var body: some View {
        List {
            ForEach(viewModel.manualTravels) { travel in
                VStack(alignment: .leading, spacing: 8) {
                    Text(travel.title)
                        .font(.headline)

                    Text(dateRangeLabel(for: travel))
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    Text("Device \(travel.sourceDeviceId)")
                        .font(.caption2)
                        .foregroundStyle(.secondary)

                    Button("Load Route") {
                        Task {
                            await viewModel.loadRoute(for: travel)
                        }
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(viewModel.isLoadingRoute)
                }
                .padding(.vertical, 4)
            }
        }
        .overlay {
            if viewModel.isLoading {
                ProgressView("Loading manual travels...")
                    .padding()
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))
            }
        }
        .task {
            await viewModel.load()
        }
        .navigationTitle("Manual Travels")
        .sheet(item: $viewModel.loadedRoute) { route in
            ManualRouteMapView(route: route)
        }
        .alert("Manual travel error", isPresented: Binding(
            get: { viewModel.errorMessage != nil },
            set: { newValue in
                if !newValue {
                    viewModel.errorMessage = nil
                }
            }
        )) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(viewModel.errorMessage ?? "Unknown error")
        }
    }

    private func dateRangeLabel(for travel: ManualTravel) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return "\(formatter.string(from: travel.from)) - \(formatter.string(from: travel.to))"
    }
}

private struct ManualRouteMapView: View {
    let route: ManualTravelViewModel.LoadedRoute
    @Environment(\.dismiss) private var dismiss
    @State private var cameraPosition: MapCameraPosition = .automatic

    var body: some View {
        NavigationStack {
            Map(position: $cameraPosition) {
                if !coordinates.isEmpty {
                    MapPolyline(coordinates: coordinates)
                        .stroke(.blue, lineWidth: 4)
                }
            }
            .navigationTitle(route.title)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
            .onAppear {
                fitCameraIfPossible()
            }
        }
    }

    private var coordinates: [CLLocationCoordinate2D] {
        route.points.map(\.coordinate)
    }

    private func fitCameraIfPossible() {
        guard !coordinates.isEmpty else {
            return
        }

        let latitudes = coordinates.map(\.latitude)
        let longitudes = coordinates.map(\.longitude)

        guard
            let minLatitude = latitudes.min(),
            let maxLatitude = latitudes.max(),
            let minLongitude = longitudes.min(),
            let maxLongitude = longitudes.max()
        else {
            return
        }

        let center = CLLocationCoordinate2D(
            latitude: (minLatitude + maxLatitude) / 2,
            longitude: (minLongitude + maxLongitude) / 2
        )
        let span = MKCoordinateSpan(
            latitudeDelta: max((maxLatitude - minLatitude) * 1.2, 0.01),
            longitudeDelta: max((maxLongitude - minLongitude) * 1.2, 0.01)
        )

        cameraPosition = .region(MKCoordinateRegion(center: center, span: span))
    }
}
