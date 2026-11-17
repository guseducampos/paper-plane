import SwiftUI

func labeled<T>(_ value: T) -> some View {
    Text("\(value)")
}

struct ContentView: View {
    var body: some View {
        labeled(1)
    }
}
