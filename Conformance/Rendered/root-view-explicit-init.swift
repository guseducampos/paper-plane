import SwiftUI

struct ContentView: View {
    private let title: String

    init() {
        print("built")
        title = "From init"
    }

    var body: some View {
        Text(title)
    }
}
