import SwiftUI

struct ContentView: View {
    let due = Date(timeIntervalSince1970: 0)
    var body: some View {
        Text("Due \(due)")
    }
}
