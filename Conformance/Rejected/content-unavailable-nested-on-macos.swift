import SwiftUI

struct ContentView: View {
    var body: some View {
        ContentUnavailableView {
            Text("Outer")
        } description: {
            Text("Has another inside")
        } actions: {
            ContentUnavailableView("Inner", systemImage: "tray", description: Text("Nested"))
        }
    }
}
