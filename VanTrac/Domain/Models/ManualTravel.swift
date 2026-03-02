import Foundation

struct ManualTravel: Identifiable, Hashable {
    let id: String
    let title: String
    let from: Date
    let to: Date
}
