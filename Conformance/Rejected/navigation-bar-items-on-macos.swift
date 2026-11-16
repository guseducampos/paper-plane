import SwiftUI

struct ContentView: View {
    var body: some View {
        NavigationStack {
            Text("Items")
                .navigationBarItems(trailing: Button("Add") { })
        }
    }
}
