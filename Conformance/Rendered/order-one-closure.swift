import SwiftUI

func note(_ name: String) -> String {
    print(name)
    return name
}

struct ContentView: View {
    var body: some View {
        VStack { Text(note("first")); Text(note("second")) }
    }
}
