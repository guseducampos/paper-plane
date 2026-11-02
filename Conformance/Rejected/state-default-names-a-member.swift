import SwiftUI

func seed() -> Int { 1 }

struct ContentView: View {
    @State private var value = seed()

    func seed() -> Int { 2 }

    var body: some View {
        Text("\(value)")
    }
}
