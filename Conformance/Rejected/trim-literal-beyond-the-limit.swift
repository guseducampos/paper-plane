import SwiftUI

struct ContentView: View {

    var body: some View {
        Circle().trim(from: 0, to: 2e9).fill(.red)
    }
}
