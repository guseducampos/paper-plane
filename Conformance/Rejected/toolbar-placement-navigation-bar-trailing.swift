import SwiftUI

struct ContentView: View {
    var body: some View {
        NavigationStack {
            Text("Body")
                .toolbar {
                    ToolbarItem(placement: .navigationBarTrailing) {
                        Button("Add") { }
                    }
                }
        }
    }
}
