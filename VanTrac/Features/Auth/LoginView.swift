import SwiftUI

struct LoginView: View {
    @StateObject private var viewModel: LoginViewModel
    let onLoginSuccess: () -> Void

    init(viewModel: LoginViewModel, onLoginSuccess: @escaping () -> Void) {
        _viewModel = StateObject(wrappedValue: viewModel)
        self.onLoginSuccess = onLoginSuccess
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Credentials") {
                    TextField("Username", text: $viewModel.username)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled(true)
                    SecureField("Password", text: $viewModel.password)
                }

                Section {
                    Button(viewModel.isLoading ? "Signing in..." : "Sign In") {
                        Task {
                            if await viewModel.login() {
                                onLoginSuccess()
                            }
                        }
                    }
                    .disabled(!viewModel.canSubmit)
                }
            }
            .navigationTitle("Login")
            .alert("Login failed", isPresented: Binding(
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
        }
    }
}

#Preview {
    LoginView(viewModel: LoginViewModel(repository: PreviewAuthRepository()), onLoginSuccess: { })
}

private struct PreviewAuthRepository: AuthRepository {
    func hasStoredSession() async -> Bool { false }

    func login(username: String, password: String) async throws -> AuthSession {
        AuthSession(
            accessToken: "demo",
            refreshToken: nil,
            expiresAt: nil,
            refreshExpiresAt: nil,
            username: username,
            role: "user"
        )
    }

    func logout() async { }
}
