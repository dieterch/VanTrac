import Foundation
import Combine
import os

@MainActor
final class LoginViewModel: ObservableObject {
    @Published var username: String = ""
    @Published var password: String = ""
    @Published var isLoading = false
    @Published var errorMessage: String?

    private let repository: AuthRepository
    private let logger = Logger(subsystem: "VanTrac", category: "Auth")

    init(repository: AuthRepository) {
        self.repository = repository
    }

    var canSubmit: Bool {
        !username.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && !password.isEmpty
            && !isLoading
    }

    func login() async -> Bool {
        guard canSubmit else {
            return false
        }

        isLoading = true
        defer { isLoading = false }

        do {
            _ = try await repository.login(username: username, password: password)
            errorMessage = nil
            logger.info("Mobile login succeeded for user: \(self.username, privacy: .private(mask: .hash))")
            return true
        } catch {
            if let apiError = error as? MobileAPIClient.ApiError {
                logger.error("Mobile login failed with API error: \(String(describing: apiError), privacy: .public)")
            } else {
                logger.error("Mobile login failed with error: \(error.localizedDescription, privacy: .public)")
            }
            errorMessage = error.localizedDescription
            return false
        }
    }
}
