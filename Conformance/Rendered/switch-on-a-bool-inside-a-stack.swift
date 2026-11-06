import SwiftUI

struct ContentView: View {
    let isCompact = true

    var body: some View {
        HStack {
            Text("Start")
            switch isCompact {
            case true:
                Image(systemName: "star")
                Text("Compact")
            case false:
                Text("Wide")
            }
            Text("End")
        }
        .padding()
    }
}
