import SwiftUI

struct ContentView: View {
    let latitude: Double? = 48.8584

    var body: some View {
        Text(latitude.map { "Latest \($0)" } ?? "No fix yet")
            .padding()
    }
}
