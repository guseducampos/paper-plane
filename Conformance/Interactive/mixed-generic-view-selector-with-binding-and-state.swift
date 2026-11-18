import SwiftUI

enum Flavor: Hashable {
    case vanilla, mint, cocoa
}

@Observable final class Theme {
    var marker = "✓"
}

struct Selector<Value: Hashable, Label: View>: View {
    @Binding var selection: Value
    let options: [Value]
    @ViewBuilder let label: (Value) -> Label
    @State private var presses = 0
    @Environment(Theme.self) private var theme

    var body: some View {
        VStack(spacing: 4) {
            ForEach(options, id: \.self) { option in
                HStack {
                    Button {
                        selection = option
                        presses += 1
                    } label: {
                        label(option)
                    }
                    Text(option == selection ? theme.marker : "-")
                }
            }
            Text("presses \(presses)")
        }
    }
}

struct ContentView: View {
    @State private var size = 1
    @State private var flavor = Flavor.vanilla
    @State private var theme = Theme()

    var body: some View {
        VStack(spacing: 8) {
            Button("Star") { theme.marker = "★" }
            Selector(selection: $size, options: [1, 2, 3]) { value in
                Text("Size \(value)")
            }
            Selector(selection: $flavor, options: [.vanilla, .mint, .cocoa]) { value in
                Text(value == .mint ? "Mint" : value == .cocoa ? "Cocoa" : "Vanilla")
            }
            Text("size \(size)")
        }
        .environment(theme)
        .frame(width: 240)
    }
}
