import SwiftUI
import Charts

struct Slice: Identifiable {
    let name: String
    let value: Double
    var id: String { name }
}

struct ContentView: View {
    let slices = [Slice(name: "Rent", value: 720), Slice(name: "Food", value: 210.5), Slice(name: "Fun", value: 64)]

    var body: some View {
        VStack(spacing: 16) {
            Chart(slices) { slice in
                SectorMark(angle: .value("Total", slice.value), innerRadius: .ratio(0.55), angularInset: 1.5)
                    .foregroundStyle(by: .value("Category", slice.name))
                    .cornerRadius(3)
            }
            .frame(width: 220, height: 180)
            Chart {
                SectorMark(angle: .value("A", 3))
                SectorMark(angle: .value("B", 1), outerRadius: .ratio(0.8))
                SectorMark(angle: .value("C", 2), innerRadius: .fixed(20), outerRadius: .inset(10))
            }
            .frame(width: 160, height: 160)
            Chart {
                BarMark(x: .value("Day", "Mon"), y: .value("Sales", 3), width: .ratio(0.5))
                BarMark(x: .value("Day", "Tue"), y: .value("Sales", 5), width: .fixed(12))
                BarMark(x: .value("Day", "Wed"), y: .value("Sales", 4), width: .inset(6))
            }
            .frame(width: 200, height: 120)
        }
        .padding()
    }
}
