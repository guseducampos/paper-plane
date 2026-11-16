import SwiftUI

struct ContentView: View {
    var body: some View {
        Text("hello")
            .task(priority: .background) {
                print("ran")
            }
    }
}
