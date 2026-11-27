import SwiftUI

struct Row: View {
    let title: LocalizedStringKey

    var body: some View {
        Text(title).bold()
    }
}

struct ContentView: View {
    let price = 1234.5
    let ratio = 0.256
    let count = 42
    let digits = 1
    let code = "EUR"
    let span = 0...2
    let day = Date(timeIntervalSince1970: 1_700_000_000)
    @State private var alerts = true

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Total: \(price, format: .currency(code: "USD"))")
            Text("\(ratio, format: .percent.precision(.fractionLength(digits)))")
            Text("\(count, format: .number) items, \(count, format: .percent) done")
            Text("Range \(price, format: .number.precision(.fractionLength(span))) or \(price, format: .number.precision(.significantDigits(2)))")
            Text("\(-price, format: .currency(code: code).sign(strategy: .always()).grouping(.never))")
            Text("\(price * 1000, format: .number.notation(.compactName)) and \(price, format: .number.notation(.scientific))")
            Text("\(day, format: .dateTime.month(.wide).day().year()) at \(day, format: .dateTime.hour().minute())")
            Text("On \(day, format: .dateTime.weekday(.wide)), \(day, style: .date) \(day, style: .time)")
            Text("Plain \(count) and \(price, specifier: "%.1f") beside \(price, format: .number)")
            Text(1500, format: .number.notation(.scientific).sign(strategy: .always()))
            Row(title: "Helper \(price, format: .currency(code: "USD"))")
            Button("Buy for \(price, format: .currency(code: "EUR"))") {}
            Label("\(count, format: .number.sign(strategy: .always()))", systemImage: "star")
            Toggle("Alerts at \(ratio, format: .percent)", isOn: $alerts)
        }
        .padding()
        .frame(width: 420)
    }
}
