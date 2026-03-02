import Foundation

struct Travel: Identifiable, Hashable {
    let id: String
    let title: String
    let deviceId: Int
    let from: Date
    let to: Date
    let distanceMeters: Double?
}
