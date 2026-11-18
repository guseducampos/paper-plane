import Charts
import SwiftUI

struct Slice: Identifiable {
    let id: Int
    let name: String
    let value: Double
}

struct ContentView: View {
    let slices = [Slice(id: 0, name: "Rent", value: 50), Slice(id: 1, name: "Food", value: 30), Slice(id: 2, name: "Fun", value: 20)]

    var body: some View {
        VStack(spacing: 12) {
            Chart(slices) { slice in
                SectorMark(angle: .value("Value", slice.value), innerRadius: .ratio(0.6))
                    .foregroundStyle(by: .value("Name", slice.name))
            }
            .chartLegend(.hidden)
            .chartBackground { _ in
                VStack {
                    Text("Total")
                    Text("$100").font(.title2.bold())
                }
            }
            .frame(height: 160)
            Chart(slices) { slice in
                BarMark(x: .value("Name", slice.name), y: .value("Value", slice.value))
            }
            .chartOverlay { _ in
                Text("Overlay").foregroundStyle(.red)
            }
            .frame(height: 120)
        }
        .padding()
        .frame(width: 300)
    }
}
