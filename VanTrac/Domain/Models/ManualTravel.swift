import Foundation

struct ManualTravel: Identifiable, Hashable {
    let id: String
    let title: String
    let sourceDeviceId: Int
    let from: Date
    let to: Date
}
