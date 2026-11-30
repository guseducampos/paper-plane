import SwiftUI

struct ContentView: View {
    var body: some View {
        NavigationStack {
            List {
                ForEach(0..<6, id: \.self) { number in
                    NavigationLink("Word \(number)", value: "word \(number)")
                }
                ForEach(0..<40, id: \.self) { number in
                    NavigationLink("Number \(number)", value: number)
                }
            }
            .navigationTitle("Rows")
            .navigationDestination(for: Int.self) { number in
                Text("Screen \(number)")
                    .onAppear { print("appear \(number)") }
                    .onDisappear { print("disappear \(number)") }
            }
        }
    }
}
