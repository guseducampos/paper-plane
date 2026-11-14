import SwiftUI
import Charts

struct ContentView: View {
    let items = [1, 2]
    var body: some View {
        VStack {
            ForEach(items, id: \.self) { item in
                let doubled = item * 2
                Text("\(doubled)")
            }
        }
    }
}
