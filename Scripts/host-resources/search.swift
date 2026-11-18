import SwiftUI

struct ContentView: View {
    @State private var query = ""
    var body: some View {
        NavigationStack {
            Text("x")
                .searchable(text: $query)
        }
        .frame(width: 320, height: 200)
    }
}
