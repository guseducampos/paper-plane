import SwiftUI

struct ContentView: View {
    @State private var count = 0

    var body: some View {
        Button("Add") { count += 1 }
            .onChange(of: count, perform: { value in print(value) })
    }
}
