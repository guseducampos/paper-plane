import SwiftUI

struct Rows<Extra, Row: View>: View {
    let extra: Extra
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

struct Grid2<Extra, Cell: View>: View {
    let extra: Extra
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

struct Labelled<Extra, Label: View>: View {
    let extra: Extra
    let value: Double
    let label: (Double) -> Label

    init(extra: Extra, value: Double, @ViewBuilder label: @escaping (Double) -> Label) {
        self.extra = extra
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
            Rows(extra: 0, titles: ["Apple", "Pear", "Fig"]) { title in
                Text(title).bold()
                Text("\(title.count) letters").font(.caption)
            }
            Grid2(extra: 0, columns: 3, rows: 2) { row, column in
                Text("\(row * 3 + column)")
                    .frame(width: 24, height: 24)
                    .background(Color.mint.opacity(0.4))
            }
            Labelled(extra: 0, value: 1.5) { amount in
                Text(amount, format: .number)
            }
            Rows(extra: 0, titles: ["Shorthand"]) { Text($0).italic() }
        }
        .frame(width: 240)
    }
}
