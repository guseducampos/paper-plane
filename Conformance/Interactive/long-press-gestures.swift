import SwiftUI

struct ContentView: View {
    @State private var held = false
    @State private var quick = 0

    var body: some View {
        VStack(spacing: 20) {
            Circle()
                .fill(held ? Color.green : Color.gray)
                .frame(width: 60, height: 60)
                .onLongPressGesture {
                    held.toggle()
                    print("held", held)
                }
            Text("Quick \(quick)")
                .padding()
                .background(Color.mint)
                .onLongPressGesture(minimumDuration: 0.2) {
                    quick += 1
                    print("quick", quick)
                }
        }
        .padding()
    }
}
