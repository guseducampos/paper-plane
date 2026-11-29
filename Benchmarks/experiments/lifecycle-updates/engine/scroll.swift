import SwiftUI

struct ContentView: View {
    @State private var appeared = 0
    @State private var disappeared = 0

    var body: some View {
        VStack(spacing: 0) {
            Text("appeared \(appeared) disappeared \(disappeared)")
            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(0..<1000, id: \.self) { index in
                        Text("row \(index)")
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .frame(height: 30)
                            .onAppear {
                                print("appear \(index)")
                                appeared += 1
                            }
                            .onDisappear {
                                print("disappear \(index)")
                                disappeared += 1
                            }
                    }
                }
            }
            .frame(height: 300)
        }
        .onChange(of: appeared) { old, new in print("onChange appeared \(old)->\(new)") }
        .onChange(of: disappeared) { old, new in print("onChange disappeared \(old)->\(new)") }
        .frame(width: 400, height: 520, alignment: .top)
    }
}
