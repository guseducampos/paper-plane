import SwiftUI

struct Settings: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        Text("Settings body")
            .navigationTitle("Settings")
            .navigationBarBackButtonHidden()
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        print("saved")
                        dismiss()
                    }
                }
            }
    }
}

struct ContentView: View {
    @State private var count = 0

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                Text("Count \(count)")
                NavigationLink("Settings") { Settings() }
            }
            .navigationTitle("Toolbar")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Reset") { count = 0 }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Add") { count += 1 }
                }
                ToolbarItem(placement: .principal) {
                    Text("Center \(count)")
                }
                ToolbarItem(placement: .bottomBar) {
                    Button("Double") { count *= 2 }
                }
            }
        }
    }
}
