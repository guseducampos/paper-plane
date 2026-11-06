import SwiftUI

struct Detail: View {
    let name: String
    @State private var taps = 0

    var body: some View {
        Button("\(name) \(taps)") { taps += 1 }
    }
}

struct ContentView: View {
    @State private var selected: String? = "a"

    var body: some View {
        VStack {
            Button("Next") {
                if selected == "a" {
                    selected = "b"
                } else if selected == "b" {
                    selected = nil
                } else {
                    selected = "a"
                }
            }
            if let selected {
                Detail(name: selected)
            } else {
                Text("None")
            }
        }
        .frame(width: 200)
    }
}
