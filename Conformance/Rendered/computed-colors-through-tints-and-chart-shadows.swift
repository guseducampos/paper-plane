import SwiftUI
import Charts

struct ContentView: View {
    var body: some View {
        VStack {
            Text("Accent").accentColor(Color.red.opacity(0.5))
            Text("Item").listItemTint(.blue.opacity(0.5))
            Text("Row").listRowSeparatorTint(Color(red: 0.2, green: 0.4, blue: 0.6))
            Text("Section").listSectionSeparatorTint(.green.opacity(0.3))
            Chart {
                BarMark(x: .value("Kind", "a"), y: .value("Value", 3)).shadow(color: .black.opacity(0.5), radius: 2)
            }
            .frame(height: 40)
        }
        .padding()
    }
}
