import SwiftUI

struct ContentView: View {
    let values = [48.8584]

    var body: some View {
        Text(values.map { "Value \($0)" }.first ?? "None")
            .padding()
    }
}
