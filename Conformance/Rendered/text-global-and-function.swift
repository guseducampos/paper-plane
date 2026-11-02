import SwiftUI

let greeting = "Hello"

func farewell() -> String {
    "Good" + "bye"
}

struct ContentView: View {
    var body: some View {
        VStack {
            Text(greeting)
            Text(farewell())
        }
    }
}
