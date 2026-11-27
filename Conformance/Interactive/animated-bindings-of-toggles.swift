import SwiftUI

struct ContentView: View {
    @State private var wide = false
    @State private var tall = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            bar(wide ? 200 : 100)
            bar(tall ? 200 : 100)
            Toggle("Wide", isOn: $wide.animation(.linear(duration: 2)))
            Toggle("Tall", isOn: $tall)
        }
        .padding()
        .frame(width: 360, alignment: .leading)
    }

    func bar(_ width: CGFloat) -> some View {
        Color.blue
            .frame(width: width, height: 8)
            .frame(width: 320, alignment: .leading)
    }
}
