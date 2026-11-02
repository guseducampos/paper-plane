import SwiftUI

let seed = 7

func initial() -> Int { seed }

struct ContentView: View {
    @State private var value = initial()

    var body: some View {
        Text("\(value)")
    }
}
