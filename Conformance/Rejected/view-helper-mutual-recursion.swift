import SwiftUI

struct ContentView: View {
    var first: some View {
        second
    }

    var second: some View {
        first
    }
    var body: some View {
        first
    }
}
