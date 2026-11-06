import SwiftUI

enum Pick {
    case named(String)
    case none
}

struct ContentView: View {
    @State private var name: String? = "Ada"
    @State private var pick = Pick.named("b")
    @State private var presses = 0

    var body: some View {
        VStack {
            Text("Presses \(presses)")
            if let name {
                Button("Go") {
                    presses += 1
                    print("go \(name)")
                }
            }
            switch pick {
            case .named(let value):
                Button("Pick") {
                    presses += 1
                    print("go \(value)")
                }
            case .none:
                Text("none")
            }
        }
        .frame(width: 200)
    }
}
