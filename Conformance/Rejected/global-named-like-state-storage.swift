import SwiftUI
let _count = 5

struct ContentView: View {
    @State private var count = 0

    func read() -> Int { _count }

    var body: some View { Text("\(read())") }
}
