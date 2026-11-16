import SwiftUI

struct ContentView: View {
    var body: some View {
        NavigationStack {
            Text("Body")
                .toolbar {
                    ToolbarItemGroup(placement: .bottomBar) {
                        Button("Add") { }
                    }
                }
        }
    }
}
