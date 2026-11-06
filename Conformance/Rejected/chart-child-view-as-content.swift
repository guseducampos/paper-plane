import Charts
import SwiftUI

struct Label: View {
    var body: some View {
        Text("a")
    }
}

struct ContentView: View {
    var body: some View {
        Chart {
            Label()
        }
    }
}
