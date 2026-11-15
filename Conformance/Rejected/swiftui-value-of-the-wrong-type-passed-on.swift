import SwiftUI

struct ContentView: View {
    let alignment: HorizontalAlignment = .leading

    var body: some View {
        HStack(alignment: alignment) { Text("a") }
    }
}
