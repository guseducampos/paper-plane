import SwiftUI

struct ContentView: View {
    @State var value = 10

    var body: some View {
        HStack {
            Button("Less") { value -= 1 }
            Text("\(value)")
            Button("More") { value += 5 }
        }
    }
}
