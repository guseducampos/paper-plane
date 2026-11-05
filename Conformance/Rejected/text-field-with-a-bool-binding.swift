import SwiftUI

struct ContentView: View {
    @State private var isOn = false

    var body: some View {
        TextField("Name", text: $isOn)
    }
}
