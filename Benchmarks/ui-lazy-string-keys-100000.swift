import SwiftUI

struct ContentView: View {
    @State private var names = (0..<100_000).map { "Name \($0)" }
    @State private var inserted = 0

    var body: some View {
        VStack(spacing: 0) {
            Button("Insert \(inserted)") {
                names.insert("Inserted \(inserted)", at: 0)
                inserted += 1
            }
            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(names, id: \.self) { name in
                        Text(name)
                            .frame(height: 30)
                    }
                }
            }
        }
        .frame(width: 400, height: 520)
    }
}
