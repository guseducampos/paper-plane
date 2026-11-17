import SwiftUI

struct ContentView: View {
    @State private var email = ""
    @State private var password = ""
    @State private var showError = false
    @State private var isLoading = false
    @FocusState private var focused: Field?

    enum Field {
        case email, password
    }

    var isValid: Bool {
        email.contains("@") && password.count >= 6
    }

    func login() async {
        isLoading = true
        try? await Task.sleep(for: .seconds(1))
        isLoading = false
        showError = !isValid
    }

    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "lock.shield")
                .font(.system(size: 64))
                .foregroundStyle(.tint)
            Text("Welcome back")
                .font(.title.weight(.semibold))
            TextField("Email", text: $email)
                .focused($focused, equals: .email)
                .textFieldStyle(.roundedBorder)
                .autocorrectionDisabled()
            TextField("Password", text: $password)
                .focused($focused, equals: .password)
                .textFieldStyle(.roundedBorder)
            if showError {
                Text("Invalid credentials")
                    .foregroundColor(.red)
                    .font(.caption)
            }
            Button {
                Task { await login() }
            } label: {
                if isLoading {
                    ProgressView()
                } else {
                    Text("Sign in").frame(maxWidth: .infinity)
                }
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .disabled(!isValid || isLoading)
            Button("Forgot password?") {}
                .font(.footnote)
        }
        .padding(32)
        .frame(maxWidth: 400)
    }
}
