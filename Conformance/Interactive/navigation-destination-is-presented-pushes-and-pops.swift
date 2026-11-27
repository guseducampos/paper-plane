import SwiftUI

struct SettingsScreen: View {
    @Binding var showing: Bool
    @State private var taps = 0
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 6) {
            Text("Settings, taps \(taps)")
            Button("Tap") { taps += 1 }
            Button("Close") { showing = false }
            Button("Dismiss") { dismiss() }
        }
        .onAppear { print("appear settings") }
        .onDisappear { print("disappear settings") }
        .task { print("task settings") }
    }
}

struct ContentView: View {
    @State private var showing = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 6) {
                Text("Root, showing \(showing)")
                Button("Show") { showing = true }
            }
            .onAppear { print("appear root") }
            .onDisappear { print("disappear root") }
            .navigationDestination(isPresented: $showing) {
                SettingsScreen(showing: $showing)
            }
        }
        .onChange(of: showing) { print("showing \(showing)") }
        .frame(width: 320, height: 200)
    }
}
