import SwiftUI
import Charts

struct Slice: Identifiable {
    let id = UUID()
    let name: String
    let value: Double
}

struct ContentView: View {
    let slices = [
        Slice(name: "Rent", value: 1200),
        Slice(name: "Food", value: 450),
        Slice(name: "Transport", value: 150),
        Slice(name: "Savings", value: 400)
    ]

    var total: Double {
        slices.reduce(0) { $0 + $1.value }
    }

    var body: some View {
        VStack(spacing: 20) {
            Text("Budget").font(.title).bold()
            Chart(slices) { slice in
                SectorMark(
                    angle: .value("Amount", slice.value),
                    innerRadius: .ratio(0.6),
                    angularInset: 2
                )
                .cornerRadius(4)
                .foregroundStyle(by: .value("Category", slice.name))
            }
            .frame(height: 260)
            .chartBackground { _ in
                Text("$\(Int(total))").font(.title2.bold())
            }
            ForEach(slices) { slice in
                HStack {
                    Text(slice.name)
                    Spacer()
                    Text("\(Int(slice.value / total * 100))%")
                }
            }
        }
        .padding()
    }
}
