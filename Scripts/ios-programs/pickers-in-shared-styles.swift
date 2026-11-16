import SwiftUI

enum Size: String, CaseIterable, Identifiable {
    case small, medium, large
    var id: String { rawValue }
}

struct ContentView: View {
    @State private var size = Size.medium
    @State private var count = 2
    @State private var day = Date(timeIntervalSince1970: 1_700_000_000)

    var body: some View {
        Form {
            Picker("Size", selection: $size) {
                ForEach(Size.allCases) { size in
                    Text(size.rawValue).tag(size)
                }
            }
            .pickerStyle(.segmented)
            Picker("Count", selection: $count) {
                ForEach(1..<5) { number in
                    Text("\(number)").tag(number)
                }
            }
            .pickerStyle(.menu)
            DatePicker("Day", selection: $day, displayedComponents: .date)
            Text("\(size.rawValue) \(count)")
        }
    }
}
