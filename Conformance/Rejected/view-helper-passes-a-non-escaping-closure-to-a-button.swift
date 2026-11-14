import SwiftUI

struct ContentView: View {
    @State private var count = 0

    func row(_ action: () -> Void) -> some View {
        Button("Add", action: action)
    }

    var body: some View {
        VStack {
            row { count += 1 }
            Text("\(count)")
        }
    }
}
