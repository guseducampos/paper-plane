import SwiftUI

struct ContentView: View {
    @State private var counter = 0

    var body: some View {
        VStack(spacing: 0) {
            Button("Counter \(counter)") { counter += 1 }
            NavigationStack {
                List(0..<5000, id: \.self) { number in
                    NavigationLink(value: number) {
                        HStack {
                            Text("Row \(number)")
                            Spacer()
                            Text(number.isMultiple(of: 3) ? "third" : "")
                        }
                    }
                }
                .navigationDestination(for: Int.self) { number in
                    Text("Detail \(number)")
                }
            }
        }
        .frame(width: 400, height: 520)
    }
}
