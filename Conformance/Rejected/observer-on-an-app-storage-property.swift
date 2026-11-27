import SwiftUI

struct ContentView: View {
    @AppStorage("count") private var count = 0 {
        didSet { print(count) }
    }

    var body: some View {
        Text("\(count)")
    }
}
