import SwiftUI

@Observable
final class Visits {
    var appeared = 0

    var summary: String {
        "\(appeared) rows appeared"
    }
}

struct LinkRow: View {
    let number: Int
    let visits: Visits

    var body: some View {
        NavigationLink(value: number) {
            Text("Row \(number)")
        }
        .onAppear { visits.appeared += 1 }
    }
}

struct ContentView: View {
    @State private var visits = Visits()
    @State private var path: [Int] = []

    var body: some View {
        VStack(spacing: 0) {
            Text(visits.summary)
            Button("Back") {
                if !path.isEmpty {
                    path.removeLast()
                }
            }
            NavigationStack(path: $path) {
                List(0..<20, id: \.self) { number in
                    LinkRow(number: number, visits: visits)
                }
                .navigationDestination(for: Int.self) { number in
                    Text("Detail \(number)")
                }
            }
            .frame(height: 240)
        }
        .frame(width: 320)
    }
}
