import SwiftUI

struct ContentView: View {
    let days = ["Mon", "Tue"]

    var body: some View {
        ForEach(days, id: \.self) { day in
            print(day)
            Text(day)
        }
    }
}
