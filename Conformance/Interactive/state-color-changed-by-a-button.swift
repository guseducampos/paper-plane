import SwiftUI

struct ContentView: View {
    @State private var color: Color = .blue
    @State private var font = Font.body
    @State private var isRed = false

    var body: some View {
        VStack {
            Circle().fill(color).frame(width: 40, height: 40)
            Text("Sample").font(font).foregroundStyle(color)
            Button("Change") {
                isRed.toggle()
                color = isRed ? .red : .blue
                font = .title
            }
        }
        .padding()
    }
}
