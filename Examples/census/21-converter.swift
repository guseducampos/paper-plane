import SwiftUI

enum Unit: String, CaseIterable, Identifiable {
    case meters, feet, kilometers, miles

    var id: Self { self }

    var perMeter: Double {
        switch self {
        case .meters: 1
        case .feet: 3.28084
        case .kilometers: 0.001
        case .miles: 0.000621371
        }
    }
}

struct ContentView: View {
    @State private var input = "1"
    @State private var from: Unit = .meters
    @State private var to: Unit = .feet

    var result: Double {
        guard let value = Double(input) else { return 0 }
        return value / from.perMeter * to.perMeter
    }

    var body: some View {
        VStack(spacing: 20) {
            TextField("Value", text: $input)
                .textFieldStyle(.roundedBorder)
                .font(.title)
            HStack {
                Picker("From", selection: $from) {
                    ForEach(Unit.allCases) { Text($0.rawValue).tag($0) }
                }
                Image(systemName: "arrow.right")
                Picker("To", selection: $to) {
                    ForEach(Unit.allCases) { Text($0.rawValue).tag($0) }
                }
            }
            Text(result.formatted(.number.precision(.fractionLength(0...4))))
                .font(.system(size: 44, weight: .bold))
            Button("Swap") {
                swap(&from, &to)
            }
        }
        .padding()
    }
}
