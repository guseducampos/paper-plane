import SwiftUI

struct RoleStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(configuration.role == .destructive ? Color.red : Color.blue)
    }
}

struct ContentView: View {
    var body: some View {
        Button("Delete", role: .destructive) {}.buttonStyle(RoleStyle())
    }
}
