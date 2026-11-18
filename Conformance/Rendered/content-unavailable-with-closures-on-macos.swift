import SwiftUI

struct ContentView: View {
    var body: some View {
        ContentUnavailableView {
            Text("Couldn't load stories")
        } description: {
            Text("Check your connection and try again.")
        } actions: {
            Button("Try Again") {}
        }
        .frame(width: 360, height: 240)
    }
}
