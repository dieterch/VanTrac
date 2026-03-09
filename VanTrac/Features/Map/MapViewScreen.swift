import SwiftUI
import MapKit

struct MapViewScreen: View {
    @Environment(\.openURL) private var openURL
    @StateObject private var viewModel: MapViewModel
    @State private var cameraPosition: MapCameraPosition = .automatic
    @State private var currentRegion: MKCoordinateRegion?
    @AppStorage("MapViewScreen.mapStyleIndex") private var persistedMapStyleIndex = 0

    let selection: TravelSelection

    init(viewModel: MapViewModel, selection: TravelSelection) {
        _viewModel = StateObject(wrappedValue: viewModel)
        self.selection = selection
    }

    var body: some View {
        Map(position: $cameraPosition, interactionModes: [.pan, .zoom, .pitch, .rotate]) {
            if !travelPolylines.isEmpty {
                ForEach(Array(travelPolylines.enumerated()), id: \.offset) { index, coordinates in
                    MapPolyline(coordinates: coordinates)
                        .stroke(shadeOfBlue(index: index, total: travelPolylines.count), lineWidth: 4)
                }
            } else if !baseCoordinates.isEmpty {
                MapPolyline(coordinates: baseCoordinates)
                    .stroke(.blue, lineWidth: 4)
            }

            ForEach(sideTripPolylines.indices, id: \.self) { index in
                MapPolyline(coordinates: sideTripPolylines[index])
                    .stroke(.orange, lineWidth: 3)
            }

            ForEach(viewModel.mapData.pois) { poi in
                Marker(poi.title, coordinate: CLLocationCoordinate2D(latitude: poi.latitude, longitude: poi.longitude))
                    .tint(.red)
            }

            ForEach(viewModel.mapData.markerLocations) { marker in
                Annotation("", coordinate: marker.coordinate, anchor: .bottom) {
                    markerButton(for: marker, tintColor: .teal.opacity(0.75))
                }
            }

            ForEach(viewModel.mapData.manualMarkerLocations) { marker in
                Annotation("", coordinate: marker.coordinate, anchor: .bottom) {
                    markerButton(for: marker, tintColor: .indigo.opacity(0.75))
                }
            }
        }
        .mapStyle(currentMapStyle)
        .onMapCameraChange { context in
            currentRegion = context.region
        }
        .overlay(alignment: .topTrailing) {
            VStack(spacing: 8) {
                Button {
                    persistedMapStyleIndex = (currentMapStyleIndex + 1) % mapStyles.count
                } label: {
                    Text(currentMapStyleLabel)
                        .font(.caption2)
                        .frame(minWidth: 64)
                }
                .buttonStyle(.bordered)

                Button {
                    adjustZoom(scale: 0.5)
                } label: {
                    Image(systemName: "plus")
                        .frame(width: 32, height: 32)
                }
                .buttonStyle(.bordered)

                Button {
                    adjustZoom(scale: 2.0)
                } label: {
                    Image(systemName: "minus")
                        .frame(width: 32, height: 32)
                }
                .buttonStyle(.bordered)
            }
            .padding(.trailing, 12)
            .padding(.top, 12)
        }
        .overlay {
            if viewModel.isLoading {
                ProgressView("Loading map...")
                    .padding()
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))
            }
        }
        .overlay(alignment: .top) {
            if let markerMessage = viewModel.markerMessage {
                Text(markerMessage)
                    .font(.footnote)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(.ultraThinMaterial, in: Capsule())
                    .padding(.top, 8)
            }
        }
        .safeAreaInset(edge: .top) {
            if viewModel.mapData.usedCache {
                Text("Offline mode: showing cached map data")
                    .font(.footnote)
                    .foregroundStyle(.primary)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(.yellow.opacity(0.25))
            }
        }
        #if DEBUG
        .safeAreaInset(edge: .top) {
            if !viewModel.mapData.debugWarnings.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    ForEach(Array(viewModel.mapData.debugWarnings.enumerated()), id: \.offset) { _, warning in
                        Text(warning)
                            .font(.footnote)
                            .foregroundStyle(.primary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(.orange.opacity(0.25))
            }
        }
        #endif
        .safeAreaInset(edge: .bottom) {
            HStack(spacing: 8) {
                Spacer(minLength: 0)
                statusItem(title: "Start", value: startDateLabel)
                statusItem(title: "End", value: endDateLabel)
                statusItem(title: "Distance", value: distanceLabel)
            }
            .padding()
            .background(.ultraThinMaterial)
        }
        .onChange(of: viewModel.mapData) { _, _ in
            fitCameraToDataIfPossible()
        }
        .task {
            await viewModel.load(selection: selection)
            fitCameraToDataIfPossible()
        }
        .alert("Failed to load map", isPresented: Binding(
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
        .navigationTitle("Map")
    }

    private var baseCoordinates: [CLLocationCoordinate2D] {
        viewModel.mapData.baseRoutePoints.map(\.coordinate)
    }

    private var sideTripPolylines: [[CLLocationCoordinate2D]] {
        viewModel.mapData.sideTrips
            .map { $0.points.map(\.coordinate) }
            .filter { !$0.isEmpty }
    }

    private var travelPolylines: [[CLLocationCoordinate2D]] {
        viewModel.mapData.travelRouteGroups
            .map { $0.map(\.coordinate) }
            .filter { !$0.isEmpty }
    }

    private var allCoordinates: [CLLocationCoordinate2D] {
        let poiCoordinates = viewModel.mapData.pois.map {
            CLLocationCoordinate2D(latitude: $0.latitude, longitude: $0.longitude)
        }
        let markerCoordinates = viewModel.mapData.markerLocations.map(\.coordinate)
        let manualMarkerCoordinates = viewModel.mapData.manualMarkerLocations.map(\.coordinate)
        return baseCoordinates + sideTripPolylines.flatMap { $0 } + poiCoordinates + markerCoordinates + manualMarkerCoordinates
    }

    private func markerButton(for marker: MapMarker, tintColor: Color) -> some View {
        Button {
            Task {
                await viewModel.didTapMarker(marker) { url in
                    openURL(url)
                }
            }
        } label: {
            VStack(spacing: 3) {
                Image(systemName: "mappin.circle.fill")
                    .font(.system(size: 18.2, weight: .semibold))
                    .foregroundStyle(.white, tintColor)
                    .padding(6)
                    .contentShape(Rectangle())

                if shouldShowWordPressTitles,
                   let title = markerLabel(for: marker) {
                    Text(title)
                        .font(.caption2)
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(.ultraThinMaterial, in: Capsule())
                }
            }
        }
        .buttonStyle(.plain)
    }

    private var distanceLabel: String {
        let measurement = Measurement(value: viewModel.mapData.totalDistanceMeters, unit: UnitLength.meters)
            .converted(to: .kilometers)

        let formatter = MeasurementFormatter()
        formatter.unitOptions = .providedUnit
        formatter.unitStyle = .short
        formatter.numberFormatter.maximumFractionDigits = 0
        formatter.numberFormatter.minimumFractionDigits = 0
        return formatter.string(from: measurement)
    }

    private var startDateLabel: String {
        travelDateFormatter.string(from: selection.from)
    }

    private var endDateLabel: String {
        travelDateFormatter.string(from: selection.to)
    }

    private var travelDateFormatter: DateFormatter {
        let formatter = DateFormatter()
        formatter.dateStyle = .short
        formatter.timeStyle = .none
        return formatter
    }

    private func statusItem(title: String, value: String) -> some View {
        VStack(spacing: 2) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(value)
                .fontWeight(.semibold)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(width: 86)
    }

    private var shouldShowWordPressTitles: Bool {
        guard let region = currentRegion else {
            return false
        }
        return region.span.latitudeDelta < 3.0 && region.span.longitudeDelta < 3.0
    }

    private func markerLabel(for marker: MapMarker) -> String? {
        if let wpTitle = viewModel.wordPressTitle(for: marker)?
            .trimmingCharacters(in: .whitespacesAndNewlines),
           !wpTitle.isEmpty {
            return wpTitle
        }

        let fallback = marker.title.trimmingCharacters(in: .whitespacesAndNewlines)
        return fallback.isEmpty ? nil : fallback
    }

    private func fitCameraToDataIfPossible() {
        let coordinates = allCoordinates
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

        let latitudeDelta = max((maxLatitude - minLatitude) * 1.3, 0.01)
        let longitudeDelta = max((maxLongitude - minLongitude) * 1.3, 0.01)

        let region = MKCoordinateRegion(
            center: center,
            span: MKCoordinateSpan(latitudeDelta: latitudeDelta, longitudeDelta: longitudeDelta)
        )

        currentRegion = region
        cameraPosition = .region(region)
    }

    private func adjustZoom(scale: Double) {
        guard var region = currentRegion else {
            fitCameraToDataIfPossible()
            return
        }

        let newLatitudeDelta = max(region.span.latitudeDelta * scale, 0.0005)
        let newLongitudeDelta = max(region.span.longitudeDelta * scale, 0.0005)
        region.span = MKCoordinateSpan(latitudeDelta: newLatitudeDelta, longitudeDelta: newLongitudeDelta)

        currentRegion = region
        cameraPosition = .region(region)
    }

    private func shadeOfBlue(index: Int, total: Int) -> Color {
        let palette: [Color] = [
            Color(red: 0.02, green: 0.18, blue: 0.55), // deep royal blue
            Color(red: 0.00, green: 0.30, blue: 0.80), // strong blue
            Color(red: 0.12, green: 0.43, blue: 0.92), // bright azure
            Color(red: 0.00, green: 0.52, blue: 0.95), // vivid sky blue
            Color(red: 0.20, green: 0.62, blue: 0.98), // light blue
            Color(red: 0.04, green: 0.45, blue: 0.68), // steel blue
            Color(red: 0.10, green: 0.35, blue: 0.58), // slate blue
            Color(red: 0.28, green: 0.70, blue: 1.00)  // cyan-blue
        ]
        guard !palette.isEmpty else {
            return .blue
        }
        return palette[index % palette.count]
    }

    private var mapStyles: [(label: String, style: MapStyle)] {
        [
            ("Standard 3D", .standard(elevation: .realistic)),
            ("Hybrid 3D", .hybrid(elevation: .realistic)),
            ("Imagery 3D", .imagery(elevation: .realistic)),
            ("Standard Flat", .standard(elevation: .flat))
        ]
    }

    private var currentMapStyle: MapStyle {
        mapStyles[currentMapStyleIndex].style
    }

    private var currentMapStyleLabel: String {
        mapStyles[currentMapStyleIndex].label
    }

    private var currentMapStyleIndex: Int {
        let count = mapStyles.count
        guard count > 0 else { return 0 }
        let remainder = persistedMapStyleIndex % count
        return remainder >= 0 ? remainder : remainder + count
    }
}
