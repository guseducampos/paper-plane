import SwiftUI

struct ContentView: View {
    @State private var showing = false
    @State private var count = 0

    var body: some View {
        VStack(spacing: 6) {
            Button("Show") { withAnimation(.easeInOut) { showing.toggle() } }
            Button("Add") { withAnimation(.smooth) { count += 7 } }
            if showing {
                Text("Opacity").transition(.opacity)
                Text("Slide").transition(.slide)
                Text("Scale").transition(.scale)
                Text("Move").transition(.move(edge: .bottom))
                Text("Asymmetric").transition(.asymmetric(insertion: .scale, removal: .opacity))
                Text("Combined").transition(.opacity.combined(with: .scale))
                Text("Push").transition(.push(from: .leading))
                Text("Offset").transition(.offset(x: 10, y: 0))
                Text("Scaled").transition(.scale(scale: 0.5, anchor: .top))
                Text("Animated").transition(AnyTransition.opacity.animation(.linear))
                Text("Identity").transition(.identity)
            }
            Text("Number \(count)").contentTransition(.numericText())
            Text("Down \(count)").contentTransition(.numericText(countsDown: true))
            Text("Faded \(count)").contentTransition(.opacity)
        }
        .padding()
        .frame(width: 220, height: 360, alignment: .top)
    }
}
