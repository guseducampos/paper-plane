import SwiftUI
import Charts
import Capabilities

struct LatestFix: View {
    @Binding var fix: Location.Fix?

    var body: some View {
        Text(fix.map { "Latest " + String($0.coordinate.latitude) } ?? "No fix yet")
            .onChange(of: fix) { _, new in
                print("changed", new?.horizontalAccuracy ?? 0)
            }
            .animation(.default, value: fix)
    }
}

struct ContentView: View {
    @State private var fix: Location.Fix?
    @State private var history: [Location.Fix] = []

    var body: some View {
        VStack(spacing: 8) {
            LatestFix(fix: $fix)
            ForEach(history, id: \.timestamp) { item in
                Text("Accuracy \(item.horizontalAccuracy, format: .number) m")
            }
            Chart(history, id: \.timestamp) { item in
                PointMark(x: .value("Longitude", item.coordinate.longitude), y: .value("Latitude", item.coordinate.latitude))
            }
            .frame(width: 160, height: 80)
            Button("Locate") {
                Task {
                    guard let located = try? await Location.current() else { return }
                    fix = located
                    history.append(located)
                    print(history.count, fix == located)
                }
            }
        }
        .padding()
    }
}
