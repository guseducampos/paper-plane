import SwiftUI

struct ContentView: View {
    @State private var count = 2

    var body: some View {
        VStack {
            ForEach(0..<count) { index in
                Text("\(index)")
            }
        }
    }
}
