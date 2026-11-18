import SwiftUI

struct Rows<Row: View>: View {
    let titles: [String]
    @ViewBuilder let row: (String) -> Row

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            ForEach(titles, id: \.self) { title in
                row(title)
            }
        }
    }
}

struct Grid2<Cell: View>: View {
    let columns: Int
    let rows: Int
    let cell: (Int, Int) -> Cell

    var body: some View {
        VStack(spacing: 2) {
            ForEach(0..<rows, id: \.self) { row in
                HStack(spacing: 2) {
                    ForEach(0..<columns, id: \.self) { column in
                        cell(row, column)
                    }
                }
            }
        }
    }
}

struct Labelled<Label: View>: View {
    let value: Double
    let label: (Double) -> Label

    init(value: Double, @ViewBuilder label: @escaping (Double) -> Label) {
        self.value = value
        self.label = label
    }

    var body: some View {
        HStack {
            label(value)
            label(value * 2).foregroundStyle(.secondary)
        }
    }
}

struct ContentView: View {
    var body: some View {
        VStack(spacing: 10) {
            Rows(titles: ["Apple", "Pear", "Fig"]) { title in
                Text(title).bold()
                Text("\(title.count) letters").font(.caption)
            }
            Grid2(columns: 3, rows: 2) { row, column in
                Text("\(row * 3 + column)")
                    .frame(width: 24, height: 24)
                    .background(Color.mint.opacity(0.4))
            }
            Labelled(value: 1.5) { amount in
                Text(amount, format: .number)
            }
            Rows(titles: ["Shorthand"]) { Text($0).italic() }
        }
        .frame(width: 240)
    }
}
