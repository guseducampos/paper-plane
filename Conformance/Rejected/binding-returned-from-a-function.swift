import SwiftUI

struct ContentView: View {
    @State private var isOn = false

    func flag() -> Binding<Bool> {
        $isOn
    }

    var body: some View {
        Toggle("On", isOn: flag())
    }
}
