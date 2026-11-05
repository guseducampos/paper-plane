import SwiftUI

struct ContentView: View {
    @State private var showsSheet = false

    var body: some View {
        Text("Main")
            .sheet(isPresented: $showsSheet) {
                Text("Sheet")
            }
    }
}
