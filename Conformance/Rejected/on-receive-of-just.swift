import SwiftUI

struct ContentView: View {
    @State private var count = 0

    var body: some View {
        Text("\(count)")
            .onReceive(Just(1)) { value in
                count += value
            }
    }
}
