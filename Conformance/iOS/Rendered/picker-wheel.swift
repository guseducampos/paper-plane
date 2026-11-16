import SwiftUI

struct ContentView: View {
    @State private var minutes = 15

    var body: some View {
        VStack {
            Text("Timer \(minutes) min")
            Picker("Minutes", selection: $minutes) {
                ForEach([5, 10, 15, 20, 30], id: \.self) { value in
                    Text("\(value)").tag(value)
                }
            }
            .pickerStyle(.wheel)
        }
    }
}
