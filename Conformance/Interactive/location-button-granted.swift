import SwiftUI
import Capabilities

struct FixRow: View {
    let fix: Location.Fix

    var body: some View {
        VStack(alignment: .leading) {
            Text("Latitude \(fix.coordinate.latitude, format: .number.precision(.fractionLength(4)))")
            Text("Longitude \(fix.coordinate.longitude, format: .number.precision(.fractionLength(4)))")
            Text("Within \(fix.horizontalAccuracy, format: .number) m")
        }
    }
}

struct ContentView: View {
    @State private var fixes: [Location.Fix] = []
    @State private var status = "Not located"

    var body: some View {
        VStack(spacing: 12) {
            Text(status)
                .font(.headline)
            ForEach(fixes.indices, id: \.self) { index in
                FixRow(fix: fixes[index])
            }
            Button("Locate") {
                Task {
                    do {
                        let fix = try await Location.current()
                        fixes.append(fix)
                        status = "Located \(fixes.count)"
                        print(fix.coordinate.latitude, fix.coordinate.longitude, fix == fixes[0])
                    } catch {
                        status = error.localizedDescription
                    }
                }
            }
        }
        .padding()
    }
}
