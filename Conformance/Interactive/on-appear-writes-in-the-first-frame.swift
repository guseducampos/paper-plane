import SwiftUI

struct ContentView: View {
    @State private var count = 0

    var body: some View {
        VStack(spacing: 0) {
            Button("Bump") { count += 100 }
            Text("count \(count)")
            ForEach(0..<17, id: \.self) { index in
                Text("row \(index)")
                    .frame(height: 20)
                    .onAppear {
                        print("appear \(index) sees \(count)")
                        count += 1
                    }
            }
        }
        .onChange(of: count) { old, new in print("onChange count \(old)->\(new)") }
        .frame(width: 400, height: 520, alignment: .top)
    }
}
