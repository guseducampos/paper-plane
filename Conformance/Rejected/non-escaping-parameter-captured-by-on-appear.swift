import SwiftUI
struct ContentView: View {
    func tagged(_ note: () -> Void) -> some View { Text("a").onAppear { note() } }
    var body: some View { tagged { print("n") } }
}
