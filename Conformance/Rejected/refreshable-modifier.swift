import SwiftUI

struct ContentView: View {
    var body: some View {
        List {
            Text("x")
        }
        .refreshable {
            print("refresh")
        }
    }
}
