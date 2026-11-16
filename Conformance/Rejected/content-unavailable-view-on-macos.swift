import SwiftUI

struct ContentView: View {
    var body: some View {
        ContentUnavailableView {
            Label("No Trips", systemImage: "airplane")
        }
    }
}
