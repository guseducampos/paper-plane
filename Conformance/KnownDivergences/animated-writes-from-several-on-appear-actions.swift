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
                ForEach(0..<6, id: \.self) { index in
                    Text("row \(index)")
                        .frame(height: 20)
                        .onAppear {
                            if index % 2 == 1 {
                                print("appear \(index) animated")
                                withAnimation(.linear(duration: 0.2)) { count += 1 }
                            } else {
                                print("appear \(index)")
                                count += 1
                            }
                        }
                }
            }
        }
        .onChange(of: count) { old, new in print("onChange count \(old)->\(new)") }
        .frame(width: 400, height: 520, alignment: .top)
    }
}
