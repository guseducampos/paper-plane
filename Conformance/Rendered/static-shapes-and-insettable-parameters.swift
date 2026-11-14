import SwiftUI

struct ContentView: View {
    let tint: Color = .indigo
    let selected = true

    var body: some View {
        VStack(spacing: 10) {
            Text("Rounded").padding(8).background(tint.opacity(selected ? 0.15 : 0.05), in: .rect(cornerRadius: 10))
            Text("Capsule").padding(8).background(.orange, in: .capsule)
            Text("Explicit").padding(8).background(.mint, in: Capsule())
            Text("Rectangle").padding(8).background(.yellow, in: .rect)
            Text("Circle").padding(20).background(in: .circle)
            Color.blue.frame(width: 60, height: 30).clipShape(.rect(cornerRadius: 8, style: .circular))
            Color.green.frame(width: 60, height: 30).clipShape(.capsule(style: .continuous))
            Color.red.frame(width: 30, height: 30).clipShape(.ellipse)
            Color.purple.frame(width: 60, height: 30).clipShape(.rect(topLeadingRadius: 12, bottomTrailingRadius: 12))
            Button("Tap") {}.contentShape(.rect)
            Text("Faded").opacity(selected ? 0.5 : 1)
        }
        .padding()
        .frame(width: 220)
    }
}
