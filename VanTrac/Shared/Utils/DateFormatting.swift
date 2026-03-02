import Foundation

enum DateFormatting {
    nonisolated static let internetDateTimeWithFractionalSeconds: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter
    }()

    nonisolated static let internetDateTime: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]
        return formatter
    }()

    nonisolated static func parseServerDate(_ value: String) -> Date? {
        if let date = internetDateTimeWithFractionalSeconds.date(from: value) {
            return date
        }
        return internetDateTime.date(from: value)
    }

    nonisolated static func encodeServerDate(_ date: Date) -> String {
        internetDateTime.string(from: date)
    }
}
