import Foundation

struct Travel: Identifiable, Hashable {
    let id: String
    let title: String
    let source: String
    let deviceId: Int
    let from: Date
    let to: Date
    let distanceMeters: Double?
}
