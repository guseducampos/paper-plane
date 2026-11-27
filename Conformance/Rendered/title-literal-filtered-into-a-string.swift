import SwiftUI

func shout(_ text: String) -> String {
    text
}

func first(_ texts: [String]) -> String {
    texts.first ?? "None"
}

struct ContentView: View {
    let prefixText = "At "
    let latitude: Double? = 48.8584
    let longitude: Double? = 2.2945
    let values = [48.8584]
    let scores = ["Paris": 48.8584]

    var body: some View {
        Text(String(latitude.map { "Hi \($0)" }!.filter { $0 != "x" }))
            .padding()
    }
}
