import SwiftUI

struct ContentView: View {
    @State private var query = ""
    @State private var scope = 0

    var body: some View {
        NavigationStack {
            Text("Body")
                .searchable(text: $query)
                .searchScopes($scope) {
                    Text("All").tag(0)
                }
        }
    }
}
