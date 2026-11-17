import SwiftUI

struct ContentView: View {
    @State private var showsSheet = true

    var body: some View {
        Text("Behind")
            .sheet(isPresented: $showsSheet) {
                Text("Sheet")
                    .presentationDetents([.medium, .medium, .large, .large])
            }
    }
}
