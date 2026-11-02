import SwiftUI

struct ContentView: View {
    var body: some View {
        Grid { GridRow { Text("a").gridCellColumns(2) } }
    }
}
