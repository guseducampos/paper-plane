import SwiftUI

struct ContentView: View {
    var body: some View {
        NavigationStack {
            Button(action: { }) {
                NavigationLink("Inner") { Text("Detail") }
            }
        }
    }
}
