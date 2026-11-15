import SwiftUI

struct ContentView: View {
    @State private var count = 0

    var body: some View {
        Text("\(count)")
            .highPriorityGesture(TapGesture(count: 2).onEnded { count += 1 })
    }
}
