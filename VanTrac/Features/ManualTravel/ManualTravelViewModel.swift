import Foundation
import Combine
import os

@MainActor
final class ManualTravelViewModel: ObservableObject {
    @Published var manualTravels: [ManualTravel] = []

    private let logger = Logger(subsystem: "VanTrac", category: "ManualTravel")

    func load() async {
        logger.info("Manual travel load requested.")
        manualTravels = []
    }
}
