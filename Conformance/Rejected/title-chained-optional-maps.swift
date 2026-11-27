import SwiftUI

struct ContentView: View {
    let other: Double? = nil
    let latitude: Double? = 48.8584

    var body: some View {
        Text(other.map { "Other \($0)" } ?? latitude.map { "Latest \($0)" } ?? "None")
            .padding()
    }
}
