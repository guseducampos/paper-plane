import SwiftUI

struct Row<Label: View, Trailing: View>: View {
    @ViewBuilder var label: () -> Label
    @ViewBuilder var trailing: () -> Trailing

    var body: some View { HStack { label(); trailing() } }
}

struct ContentView: View {
    var body: some View {
        Row {
            Text("a")
        } accessory: {
            Text("b")
        }
    }
}
