import SwiftUI

struct Badge: View {
    @AppStorage("count") private var count = 0
    var body: some View { Text("\(count)") }
}

struct ContentView: View {
    @AppStorage("count") private var count = 5
    var body: some View { VStack { Text("\(count)"); Badge() } }
}
