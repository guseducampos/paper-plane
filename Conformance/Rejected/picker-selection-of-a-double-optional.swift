import SwiftUI

struct ContentView: View {
    @State private var choice: Int?? = nil
    var body: some View {
        Picker("Choice", selection: $choice) {
            Text("One").tag(1)
        }
    }
}
