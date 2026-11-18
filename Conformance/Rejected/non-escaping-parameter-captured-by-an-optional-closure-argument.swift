import SwiftUI

func run(_ action: (() -> Void)?) {
    action?()
}

func outer(_ greet: () -> Void) {
    run { greet() }
}

struct ContentView: View {
    var body: some View {
        Text("a").onAppear { outer { print("hi") } }
    }
}
