import SwiftUI

struct Detail: View {
    @Binding var showing: Bool
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        Button("Dismiss and read") {
            dismiss()
            print("after dismiss showing \(showing)")
        }
        .onAppear { print("appear detail") }
        .onDisappear { print("disappear detail") }
    }
}

struct ContentView: View {
    @State private var showing = false

    var body: some View {
        NavigationStack {
            Button("Show") { showing = true }
                .onAppear { print("appear root") }
                .onDisappear { print("disappear root") }
                .navigationDestination(isPresented: $showing) {
                    Detail(showing: $showing)
                }
        }
        .onChange(of: showing) { print("showing \(showing)") }
        .frame(width: 320, height: 200)
    }
}
