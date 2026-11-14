import SwiftUI

struct ContentView: View {
    @State private var email = "ada@example.com"
    @State private var remember = true

    var isValid: Bool { email.hasSuffix(".com") && email.count > 5 }

    var body: some View {
        VStack(spacing: 14) {
            Image(systemName: "lock.shield.fill")
                .foregroundStyle(.tint)
            Text("Welcome back")
                .font(.title2.bold())
            TextField("Email", text: $email)
                .textFieldStyle(.roundedBorder)
            Toggle("Remember me", isOn: $remember)
            Button("Continue") {}
                .buttonStyle(.borderedProminent)
                .disabled(!isValid)
            if isValid {
                Text("Ready")
                    .font(.footnote)
                    .foregroundStyle(.green)
            } else {
                Text("Enter your email")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(24)
        .frame(width: 300)
    }
}
