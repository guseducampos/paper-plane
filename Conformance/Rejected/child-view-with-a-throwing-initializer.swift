import SwiftUI

enum NameError: Error {
    case empty
}

struct Greeting: View {
    let name: String

    init(name: String) throws {
        if name.isEmpty { throw NameError.empty }
        self.name = name
    }

    var body: some View {
        Text("Hello \(name)")
    }
}

struct ContentView: View {
    var body: some View {
        VStack {
            Greeting(name: "")
        }
    }
}
