import SwiftUI

struct ContentView: View {
    var title = "Hello" {
        didSet { print(title) }
    }

    var body: some View {
        Text(title)
    }
}
