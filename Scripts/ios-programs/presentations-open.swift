import SwiftUI

struct ContentView: View {
    @State private var showsSheet = true
    @State private var showsAlert = false

    var body: some View {
        VStack(spacing: 12) {
            Text("Behind the sheet")
            Button("Alert") { showsAlert = true }
        }
        .sheet(isPresented: $showsSheet) {
            VStack(spacing: 8) {
                Text("A sheet").font(.title2)
                Button("Close") { showsSheet = false }
            }
            .padding()
        }
        .alert("Saved", isPresented: $showsAlert) {
            Button("OK") { }
        }
    }
}
