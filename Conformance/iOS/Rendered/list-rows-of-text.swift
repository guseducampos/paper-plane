import SwiftUI

struct ContentView: View {
    private let names = (0..<200).map { "Name \($0)" }

    var body: some View {
        List(names, id: \.self) { name in
            Text(name)
        }
    }
}
