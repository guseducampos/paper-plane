import SwiftUI

struct ContentView: View {
    @State private var isOn = false

    func row(_ flag: Bool) -> some View {
        Toggle("On", isOn: $flag)
    }

    var body: some View {
        row(isOn)
    }
}
