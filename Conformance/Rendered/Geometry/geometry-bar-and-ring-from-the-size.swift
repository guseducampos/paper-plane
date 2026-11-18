import SwiftUI

struct ContentView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            GeometryReader { proxy in
                RoundedRectangle(cornerRadius: 4)
                    .fill(.blue)
                    .frame(width: proxy.size.width / 2, height: 20)
            }
            .frame(height: 20)
            GeometryReader { proxy in
                let side = min(proxy.size.width, proxy.size.height)
                Circle()
                    .stroke(.orange, lineWidth: 6)
                    .frame(width: side, height: side)
            }
            .frame(height: 80)
            GeometryReader { _ in
                Text("no size needed")
            }
            .frame(height: 24)
        }
        .padding()
        .frame(width: 240)
    }
}
