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
            GeometryReader { proxy in
                Text("height \(proxy.size.height)")
                    .onChange(of: proxy.size.height) { old, new in print("reader onChange \(old)->\(new)") }
            }
            .frame(height: CGFloat(20 + count))
            if shows {
                ForEach(0..<17, id: \.self) { index in
                    Text("row \(index)")
                        .frame(height: 20)
                        .onAppear {
                            print("appear \(index)")
                            count += 1
                        }
                }
            }
        }
        .onChange(of: count) { old, new in print("onChange count \(old)->\(new)") }
        .frame(width: 400, height: 520, alignment: .top)
    }
}
