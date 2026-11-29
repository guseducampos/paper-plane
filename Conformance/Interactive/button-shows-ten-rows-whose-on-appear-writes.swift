import SwiftUI

struct ContentView: View {
    @State private var shows = false
    @State private var count = 0

    var body: some View {
        VStack(spacing: 0) {
            Button("Show") {
                print("action")
                shows = true
            }
            Text("count \(count)")
            if shows {
                ForEach(0..<10, id: \.self) { index in
                    Text("row \(index)")
                        .frame(height: 20)
                        .onAppear {
                            print("appear \(index) sees \(count)")
                            count += 1
                        }
                }
            }
            Button("Hide") {
                print("hide")
                shows = false
            }
        }
        .onChange(of: shows) { old, new in print("onChange shows \(old)->\(new) count \(count)") }
        .onChange(of: count) { old, new in print("onChange count \(old)->\(new)") }
        .frame(width: 400, height: 520, alignment: .top)
    }
}
