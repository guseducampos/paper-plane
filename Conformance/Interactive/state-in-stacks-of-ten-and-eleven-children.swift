import SwiftUI

struct Counter: View {
    let name: String
    @State private var count = 0

    var body: some View {
        Button("\(name) \(count)") { count += 1 }
    }
}

struct ContentView: View {
    @State private var outer = 0

    var body: some View {
        VStack(alignment: .leading) {
            Button("Parent \(outer)") { outer += 1 }
            HStack(alignment: .top) {
                VStack(alignment: .leading) {
                    Counter(name: "A")
                    Text("2"); Text("3"); Text("4"); Text("5"); Text("6"); Text("7"); Text("8"); Text("9")
                    Text("Outer \(outer)")
                }
                VStack(alignment: .leading) {
                    Counter(name: "B")
                    Text("2"); Text("3"); Text("4"); Text("5"); Text("6"); Text("7"); Text("8"); Text("9"); Text("10")
                    Text("Outer \(outer)")
                }
            }
        }
        .padding()
    }
}
