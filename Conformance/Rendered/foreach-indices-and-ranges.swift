import SwiftUI

let names = ["Ada", "Grace", "Alan"]

struct ContentView: View {
    let count = 2

    var body: some View {
        VStack {
            ForEach(names.indices, id: \.self) { index in
                Text("\(index): \(names[index])")
            }
            ForEach(0..<count, id: \.self) { index in
                Text("Item \(index)")
            }
            ForEach(1...2, id: \.self) { index in
                Text("Closed \(index)")
            }
        }
    }
}
