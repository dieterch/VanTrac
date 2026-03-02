import Foundation
import Combine

@MainActor
final class ManualTravelViewModel: ObservableObject {
    @Published var manualTravels: [ManualTravel] = []

    func load() async {
        manualTravels = []
    }
}
