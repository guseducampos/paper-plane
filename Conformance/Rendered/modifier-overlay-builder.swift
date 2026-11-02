import SwiftUI

struct ContentView: View {
    var body: some View {
        Text("Under").overlay { Text("Over").opacity(0.5) }
    }
}
