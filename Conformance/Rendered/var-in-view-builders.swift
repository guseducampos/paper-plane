import SwiftUI

struct ContentView: View {
    let days = ["Mon", "Tue"]

    var body: some View {
        VStack {
            var title = "Days"
            Text(title)
            ForEach(days, id: \.self) { day in
                var label = day
                Text(label)
            }
            if days.count > 1 {
                var count = days.count
                Text("\(count)")
            }
        }
        .padding()
    }
}
