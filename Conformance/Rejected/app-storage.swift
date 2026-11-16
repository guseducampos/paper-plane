import SwiftUI

struct ContentView: View {
    @AppStorage("name") private var name = "x"

    var body: some View {
        Text(name)
    }
}
