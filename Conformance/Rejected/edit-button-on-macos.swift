import SwiftUI

struct ContentView: View {
    @State private var items = ["a", "b"]

    var body: some View {
        VStack {
            EditButton()
            List {
                ForEach(items, id: \.self) { Text($0) }
            }
        }
    }
}
