import SwiftUI

struct ContentView: View {
    @State private var shows = false
    @State private var count = 0
    @State private var started = 0

    var body: some View {
        VStack(spacing: 0) {
            Button("Show") {
                print("action")
                shows = true
            }
            Text("count \(count) started \(started)")
            if shows {
                ForEach(0..<17, id: \.self) { index in
                    Text("row \(index)")
                        .frame(height: 20)
                        .onAppear {
                            print("appear \(index)")
                            count += 1
                        }
                        .task {
                            print("task \(index) starts sees count=\(count)")
                            started += 1
                        }
                }
            }
        }
        .onChange(of: count) { old, new in print("onChange count \(old)->\(new)") }
        .onChange(of: started) { old, new in print("onChange started \(old)->\(new)") }
        .frame(width: 400, height: 520, alignment: .top)
    }
}
