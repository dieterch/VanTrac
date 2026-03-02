//
//  ContentView.swift
//  VanTrac
//
//  Created by Dieter Chvatal on 28.02.26.
//

import SwiftUI
import MapKit

struct ContentView: View {
    @State private var cameraPosition: MapCameraPosition = .region(
        MKCoordinateRegion(
            center: CLLocationCoordinate2D(latitude: 37.3346, longitude: -122.0090),
            span: MKCoordinateSpan(latitudeDelta: 0.08, longitudeDelta: 0.08)
        )
    )

    var body: some View {
        NavigationStack {
            Map(position: $cameraPosition)
                .ignoresSafeArea(edges: .bottom)
                .navigationTitle("VanTrac")
        }
    }
}

#Preview {
    ContentView()
}
