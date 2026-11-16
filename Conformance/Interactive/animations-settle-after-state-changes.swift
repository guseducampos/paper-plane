import SwiftUI

struct ContentView: View {
    @State private var expanded = false
    @State private var count = 0
    @State private var angle = 0.0
    @State private var pulse = false
    @State private var log: [String] = []

    var body: some View {
        VStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 8)
                .fill(expanded ? Color.blue : Color.orange)
                .frame(width: expanded ? 160 : 80, height: 40)
                .animation(.easeInOut, value: expanded)
            Text("Count \(count)")
                .scaleEffect(count % 2 == 0 ? 1 : 1.5)
                .animation(.spring(response: 0.3, dampingFraction: 0.7), value: count)
            Rectangle()
                .fill(Color.green)
                .frame(width: 30, height: 30)
                .rotationEffect(.degrees(angle))
                .animation(nil, value: angle)
            Circle()
                .fill(Color.purple)
                .frame(width: 20, height: 20)
                .opacity(pulse ? 0.3 : 1)
                .offset(x: pulse ? 20 : 0)
                .blur(radius: pulse ? 2 : 0)
                .animation(.easeIn(duration: 0.5), value: pulse)
            Button("Toggle") { withAnimation { expanded.toggle() } }
            Button("Count") {
                let doubled = withAnimation(.easeInOut(duration: 0.4)) { () -> Int in
                    count += 1
                    return count * 2
                }
                log.append("doubled \(doubled)")
                print("doubled", doubled)
            }
            Button("Turn") {
                withAnimation(.linear(duration: 1).delay(0.2).speed(2)) { angle += 90 }
                print("turned", angle)
            }
            Button("Nested") {
                withAnimation(.bouncy) {
                    count += 10
                    withAnimation(nil) { expanded.toggle() }
                }
                print("nested", count, expanded)
            }
            Button("Pulse") {
                withAnimation(.snappy(duration: 0.2).repeatCount(2, autoreverses: false)) { pulse.toggle() }
            }
            Text(log.joined(separator: ", "))
        }
        .padding()
    }
}
