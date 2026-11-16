import SwiftUI

struct ContentView: View {
    @State private var title = "Draft"

    var body: some View {
        NavigationStack {
            Text("Editable")
                .navigationTitle($title)
        }
    }
}
