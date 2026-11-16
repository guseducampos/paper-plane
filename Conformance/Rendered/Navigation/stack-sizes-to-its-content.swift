import SwiftUI

struct ContentView: View {
    var body: some View {
        NavigationStack {
            Text("Small")
                .navigationTitle("Title")
        }
        .background(Color.yellow)
        .frame(width: 300, height: 200)
    }
}
