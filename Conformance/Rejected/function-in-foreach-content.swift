import SwiftUI

struct ContentView: View {
    let days = ["Mon", "Tue"]

    var body: some View {
        ForEach(days, id: \.self) { day in
            func label() -> String { day }
            Text(label())
        }
    }
}
