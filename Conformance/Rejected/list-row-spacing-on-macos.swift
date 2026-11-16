import SwiftUI

struct ContentView: View {
    var body: some View {
        List {
            Text("One")
            Text("Two")
        }
        .listRowSpacing(8)
    }
}
